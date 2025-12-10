(:~ 

Convierte la salida de la consulta en la base de datos al format JSON que usa la factura electrònica

 ~:)

declare variable $config external := "";
declare variable $json external := ""; (:~   file:read-text("C:\Repos\fe-quantum\insumos\json\112-db.json"); ~:)


declare variable $jsonopt :=  map { "lax": true(), "format" : if( starts-with( db:system()//version, "8" ) ) then "map" else "xquery"} ;

 let $i := json:parse( $json, map { "lax": true()} )
 let $e := head( $i/json/_ )


let $r := map {
    "config": $config,
    "fetrans": $e/code/string(),
    "date": $e/created_at/string(),
    "order": $e/code/string(),
    "file_type": "1",
    "type_document": 13,
    "document": $e/surname/string(),
    "city_code": "01001",
    "notes": "",
    "person_phone": $e/phone/string(),
    "person_address": $e/address_1/string(),
    "person_name": $e/nom_cliente/string(),
    "email": $e/email/string(),
    "city": upper-case($e/city),
    "state_code": "01",
    "state": $e/city/string(),
    "country": substring( $e/country, 1, 2),
    "total_amount": $e/subtotal/number(),
    "subtotal": $e/subtotal/number(),
    "total_before_tax": $e/subtotal/number(),
    "total": $e/total/number(),
    "tip": 0,
   "items":  array { for $d in $i/json/_ 

        let $quantity := $d/quantity/number()

        (:~ 
        
        **** Calculos sin impuesto incluidos

        let $price := $d/unit_price/number()

        let $before-tax := $d/price_without_tax/number() * $quantity
        let $tax-base := $before-tax
        let $tax := $d/total_tax_value/number()
        let $tax-percent := round( $tax div $tax-base * 100 ) ~:)

        (:~ Calculos con impuestos incluidos ~:)

        let $tax := $d/total_tax_value/number()
        let $before-tax := $d/price_without_tax/number() * $quantity - $tax

        let $price := $before-tax div $quantity

        let $tax-base := $before-tax
        let $tax-percent := round( $tax div $tax-base * 100 )

        return  map {
            "code": $d/product_id/string(),
            "description": $d/nombre_item/string(),
            "quantity": $quantity,
            "amount_unitary": $price,
            "discount": $d/discount/number(),
            "discount_percent": $d/discount_percentage/number(),
            "amount_before_tax": $before-tax,
            "taxes": array{
                if( $tax > 0 ) then
                map {
                    "percent": $tax-percent,
                    "scheme": "01",
                    "name": "IVA",
                    "tax": $tax,
                    "base": $tax-base,
                    "index": 1,
                    "fixed": "false"
                } else (
                   map {
                    "percent": 0,
                    "scheme": "01",
                    "name": "IVA",
                    "tax": 0,
                    "base": $tax-base,
                    "index": 1,
                    "fixed": "false"
                } 
                )
            }
        }
   }
}

(: return $i :)

return json:serialize( $r )