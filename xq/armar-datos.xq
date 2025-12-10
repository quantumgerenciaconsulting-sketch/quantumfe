declare variable $db-items external := file:read-text("C:\Users\wd\Downloads\darley\20220826\json\dbitems.json");
declare variable $info external := file:read-text("C:\Users\wd\Downloads\darley\20220826\json\info.json");

declare function local:read-ini( $path ){
   let $txt := file:read-text-lines($path)
   let $m := for $line in $txt 
   return map:entry( substring-before($line,"="), substring-after($line,"=")  )
   return map:merge($m)
};

(: Representa un numero grande en formato admisible por la DIAN :)
declare function local:formato-numero($n){
   format-number(xs:decimal($n),'0.00')
};

(: Normaliza la configuracion para definit el tipo de impuesto por cada impuesto en Pixel :)
declare function local:normalizar-impuestos( $cfg ){
  (: IVAs : usa la lista de impuestos en indice-iva-19 e indiie-iva de prefijo.ini :)
    let $ivas := ( tokenize( $cfg("indice-iva"), "," ), tokenize( $cfg("indice-iva-19"), "," ) )
    
    let $_ := trace($ivas)
    
    let $cfg-iva := for $i in $ivas 
      return map {
        $i : map {
            "scheme": "01",
            "name": "IVA",
            "fixed": false()
          }
      }
    
  (: ICOs :)
    let $icos := tokenize( $cfg("indice-ico"), "," )  
    
    let $cfg-ico := for $i in $icos 
      return map {
        $i : map {
            "scheme": "04",
            "name": "INC",
            "fixed": false()
          }
      }
  
  (: ZZ :)

    let $zzs := tokenize( $cfg("indice-rentas-1"), "," ) 
    
    let $cfg-zz-1 := for $i in $zzs 
      return map {
        $i : map {
            "scheme": "ZZ",
            "name": $cfg("nombre-rentas-1"),
            "fixed": true()
          }
      }
  
    let $zzs := tokenize( $cfg("indice-rentas-2"), "," ) 
    
    let $cfg-zz-2 := for $i in $zzs 
      return map {
        $i : map {
            "scheme": "ZZ",
            "name": $cfg("nombre-rentas-2"),
            "fixed": true()
          }
      }  
      
      
  return map:merge( ($cfg-iva, $cfg-ico, $cfg-zz-1,  $cfg-zz-2 ) )
};


(: Arma los impuestos que aplican a un item de la factura :)
declare function local:impuestos-item( $item, $cfg ){
  let $taxes := 
  for $i in map:keys($cfg)
    return 
      if ( $item/*[ lower-case( name() ) = concat( "applytax", $i  )] = "1" )  then  (: Si aplica :)
        let $c := $cfg( $i )
        return
        map {
          (: "cfg": $c, :)
          "index": $i,
          "scheme": $c("scheme"),
          "name": $c("name"),
          "fixed": $c("fixed"),
          "base": sum([xs:decimal($item/COSTEACH) * xs:decimal($item/QUAN), xs:decimal($item/Discount)]),
          "percent": $item/*[ name() = "TAXRATE" || $i]/string(),
          "tax" : if( $c("fixed")  ) then
              trace( $item/*[ name() = "calc__tax__" || $i]/string(),   "calc_tax_" || $i || " : "  )
          else
              $item/*[ name() = "TAX" || $i]/string()          
        }      
        else () 
  return  if(empty($taxes)) then 
    array {
      map {
          "index": 0,
          "scheme": "01",
          "name":  "IVA",
          "fixed": false(),
          "base": sum([xs:decimal($item/COSTEACH) * xs:decimal($item/QUAN), xs:decimal($item/Discount)]),
          "percent": "0",
          "tax" : "0"          
        }
    }
  else 
    array { $taxes }  
};

let $solicitud-llf := $info
let $db-items-list := json:parse($db-items)
let $s :=  json:parse($solicitud-llf)/*/info
let $db-items-list := json:parse($db-items)

let $cfg := local:read-ini("..\config\prefijo.ini")

let $cfg-tax := local:normalizar-impuestos(  $cfg )

let $tip := (max( $db-items-list/*/detalles/_/GratAmount))

let $subtotal := (head($db-items-list/*/detalles/_/NETTOTAL))

let $total := (head($db-items-list/*/detalles/_/FINALTOTAL))

(: Verificar que la consulta si haya traido datos :)
let $chk := if( count($db-items-list/*/detalles/*) > 0 ) then "ok"
  else error( QName("crd:error","nodata"), "La tirilla de venta solicitada no existe en la base de datos" )
  


let $items := for $i in $db-items-list/*/detalles/*
return map{
    "description": $i/DESCRIPT/string(),
    "quantity": $i/QUAN/string(),
    "amount_unitary": $i/COSTEACH/string(),
    "discount": 0,
    "amount_before_tax": format-number(sum([xs:decimal($i/COSTEACH) * xs:decimal($i/QUAN), xs:decimal($i/Discount)]), "0.##"),
    "code": $i/PRODNUM/string(),
    "discount_percent": 0,    
    "imp1_percent": $i/*[ name() = "TAXRATE" || $cfg("indice-ico")]/string(),
    "imp2_percent": $i/*[ name() = "TAXRATE" || $cfg("indice-iva-19")]/string(),
    "imp3_percent": "0",
    "imp4_percent": "0",
    "imp5_percent": "0",
    "fixed_tax1": $i/*[ name() = "TAXRATE" || $cfg("indice-rentas-1")]/string(),
    "fixed_tax1_name": $cfg("nombre-rentas-1"),
    "fixed_tax2": $i/*[ name() = "TAXRATE" || $cfg("indice-rentas-2")]/string(),
    "fixed_tax2_name": $cfg("nombre-rentas-2"),
    "taxes": local:impuestos-item( $i, $cfg-tax )
    
}

let $iva := round-half-to-even( sum( for $i in $items return (xs:decimal($i("amount_before_tax")) * xs:decimal($i("imp2_percent")) * 0.01 ) ) )

let $ico := round-half-to-even( sum( for $i in $items return (xs:decimal($i("amount_before_tax")) * xs:decimal($i("imp1_percent")) * 0.01 ) ) )

let $datos-factura := map {   "sequential": "",
    "order": $s/numero__pedido/string(),
    "date":$s/fecha__tirilla__pos/string(),
    "person_name": $s/nombre__adquiriente/string() || " " || $s/apellido__adquiriente/string(),
    "type_document":  $s/tipo__documento__cliente/string(),
    "document": $s/numero/string(),
    "city":  $s/ciudad__cliente/nombre/string(),
    "city_code": $s/ciudad__cliente/codigo/string(),
    "state" : $s/depto__cliente/nombre/string(),
    "state_code":  $s/depto__cliente/codigo/string(),
    "person_address": $s/direccion__cliente/string(),
    "person_phone": $s/telefono__cliente/string(),
    "email": $s/email__cliente/string(),
    "subtotal": $subtotal/string(),
    "ico_8":  local:formato-numero( $ico ),
    "tax_quantity": local:formato-numero( $iva ),
    "iva_10": "0",
    "iva_5": "0",
    "exempt": "0",
    "total_disscount": "0",
    "tip":local:formato-numero($tip),
    "total_amount": local:formato-numero( $total + $tip ),
	"notes": $s/observaciones/string(),
    "items": array { $items, $cfg }
}
        
return ((: $cfg, $cfg-tax, $datos-factura :)  json:serialize( $datos-factura )  )
