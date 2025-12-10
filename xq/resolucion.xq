declare variable $file-path external := "c:\repos\archivos-chili-system";
declare variable $active-prefix external := "F140";


(: Cuenta el numero de archivos en una carpeta que cumplen un platron de nombre :)
declare function local:contar-archivos( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  return count( $list )
};

(: 
  Obtiene la lista de archivos en una carpeta, con su fecha de ultima modificacion 
:)
declare function local:listar-fecha( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  
  let $temp :=
    for $f in $list 
      return element file {
        attribute name { $f },
        attribute num{ xs:int( substring-after( substring-before( $f, "." ), $active-prefix ) ) },
        attribute date { file:last-modified( $ruta || "\" || $f ) }
      }
  
  return element list {
     for $f in $temp order by $f/@date 
        return $f
  }
};

(: 
  Obtiene la lista de archivos en una carpeta, ordenados por numero de factura
:)
declare function local:listar-num( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  
  let $temp :=
    for $f in $list 
      return element file {
        attribute name { $f },
        attribute num{ xs:int( fn:analyze-string( $f, "\d+")/*:match[1] ) },
        attribute date { file:last-modified( $ruta || "\" || $f ) }
      }
  
  return element list {
     for $f in $temp order by $f/@num
        return $f
  }
};


(: Genera el informe de archivos a partir de la lista ordenada por nombre :)
declare function local:informe-nombres( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )

  return element entry {
    attribute count { count( $list ) },
    attribute min { min($list) },
    attribute max { max($list) },
    attribute first-file { min($list/@date)   },
    attribute first-date { min($list/@date)   },
    attribute last-date { max($list/@date)   },
    attribute last-file { max($list/@date) }
  }
  
};

(: Genera el informe de archivos a partir de la lista ordenada por fecha :)
declare function local:informe-fechas( $ruta, $patron ){
  let $list := local:listar-fecha( $ruta, $patron )

  return element entry {
    attribute count { count( $list/file ) },
    attribute min { min($list/file/@num) },
    attribute max { xs:int(max($list/file/@num)) },
    attribute last-hour { count( $list/file[ @date > (current-dateTime() - xs:dayTimeDuration("PT1H") ) ] ) },
    attribute last-day { count( $list/file[ @date > dateTime(current-date(),xs:time("00:00:00") ) ] )  },
    element first-file { $list/file[1]   },
    element last-file { $list/file[last()] }
  }
  
};

declare function local:ultimo-enviado( $ruta,$resolucion ){
  let $i := local:informe-fechas( $ruta, "*.json" )
  
  return $i/@max/string()
};


let $test-res := map {
  "ExtensionData": (),
  "OperationCode": "100",
  "OperationDescription": "Acción completada OK.",
  "ResponseList": [
    map {
      "ExtensionData": (),
      "ResolutionNumber": "18760000001",
      "ResolutionDate": "0001-01-01",
      "Prefix": "SETP",
      "FromNumber": 990000000,
      "ToNumber": 995000000,
      "ValidDateFrom": "2019-01-19",
      "ValidDateTo": "2030-01-19",
      "TechnicalKey": "fc8eac422eba16e22ffd8c6f94b3f40a6e38162c"
    }
  ]
}
let $resoluciones := if(  $active-prefix = 'SETP' ) then $test-res else json-doc("..\config\resolucion.json")

(: Este es un ciclo pendejo para buscar dentro de un map por pereze de convertir a XML el JSON :)
let $r := for $item in array:flatten($resoluciones("ResponseList")) where $item("Prefix") = $active-prefix
    let $lista-archivos:= file:list($file-path||"\temp\json",false(),$active-prefix||"*.json")
    return if(count($lista-archivos) = 0) then
        (: No hay archivos en la carpeta :)
         ( $active-prefix ||format-number($item("FromNumber"),'#') )
    else
        try{           
          (: Tomar el numero del ultimo archivo :)
          ( $active-prefix ||xs:integer(local:ultimo-enviado($file-path||"\temp\json",$active-prefix)) + 1 (: , trace( "ultimo") :) )
        } 
        catch * 
        {  
          (: No hay archivo scon el mismo prefijo :)
          ( $active-prefix ||format-number($item("FromNumber"),'#') (: , trace("no hay"), $err:description :) )
        }
        
return ( $r(: , local:ultimo-enviado($file-path||"\temp\json",$active-prefix) :) ) 























