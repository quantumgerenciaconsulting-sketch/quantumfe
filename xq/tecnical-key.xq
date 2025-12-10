declare variable $numerodian external := "";
declare variable $config external := "";


declare function local:usar-resolucion( $numerodian, $res ){
	if ( not(starts-with( $numerodian, $res("Prefix") ) ) ) then 
	(:~ Descartar porque el prefijo no ocrresponde ~:)
		false()
	else
		let $nro := substring-after( $numerodian, $res("Prefix") ) 
		(:~ Determinar si el prefijo es completo, o solo una parte ~:)
		return xs:boolean( string( number( $nro )) != "NaN" )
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

let $resoluciones := if (  starts-with( $numerodian, 'SETP' ) ) then $test-res
  else json-doc("..\..\config\" || $config || "\resolucion.json")
(:~ Obtiene el tecnical id apartir del prefijo en el config ~:)
return try { 
  for $index in (1 to array:size($resoluciones("ResponseList"))) return
			if ( local:usar-resolucion( $numerodian, $resoluciones("ResponseList")($index) )  ) then 
        $resoluciones("ResponseList")($index)("TechnicalKey")
    else
        ()
        
} catch * {
  error( QName( "crd:error", "error"), "No es posible cargar el archivo de resoluciones de facturación. Asegurese de ejecutar la regla x-resoluciones e intente de nuevo" )
}