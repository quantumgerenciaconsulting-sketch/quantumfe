declare namespace fe="http://www.dian.gov.co/contratos/facturaelectronica/v1";
declare namespace cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" ;
declare namespace cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2";
declare namespace cdt="urn:DocumentInformation:names:specification:ubl:colombia:schema:xsd:DocumentInformationAggregateComponents-1" ;
declare namespace clm54217="urn:un:unece:uncefact:codelist:specification:54217:2001" ;
declare namespace clm66411="urn:un:unece:uncefact:codelist:specification:66411:2001" ;
declare namespace clmIANAMIMEMediaType="urn:un:unece:uncefact:codelist:specification:IANAMIMEMediaType:2003" ;
declare namespace cts="urn:carvajal:names:specification:ubl:colombia:schema:xsd:CarvajalAggregateComponents-1"; 
declare namespace ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" ;
declare namespace grl="urn:General:names:specification:ubl:colombia:schema:xsd:GeneralAggregateComponents-1"; 
declare namespace qdt="urn:oasis:names:specification:ubl:schema:xsd:QualifiedDatatypes-2" ;
declare namespace sts="http://www.dian.gov.co/contratos/facturaelectronica/v1/Structures" ;
declare namespace udt="urn:un:unece:uncefact:data:specification:UnqualifiedDataTypesSchemaModule:2" ;
declare namespace xsi="http://www.w3.org/2001/XMLSchema-instance" ;
declare namespace r="http://www.dian.gov.co/servicios/facturaelectronica/ReportarFactura";

import module namespace crd="urn:crd:fe-util" at "../xq/fe-util.xqm";
import module namespace dian="crd:dian:uuids" at "../xq/dian-uuid.xqm";

(: Datos de entrada :)
declare variable $data external := file:read-text( "C:\Repos\fe-quantum\insumos\json\121.json"  );
  

declare variable $cufe external := "*TBD* CUFE";
declare variable $ProfileExecutionID external := "2";
declare variable $SoftwareSecurityCode external := "*TBD* sec code";
declare variable $numerodian external :="SETP2651";
declare variable $config external := "demo";
declare variable $config-cnt external := file:read-text( "..\..\config\" || $config || "\config.json" );

declare variable $jsonopt :=  map { "format" : if( starts-with( db:system()//version, "8" ) ) then "map" else "xquery"} ;

(: Calcula el digito de verificacion de un NIT o Cedula :)
declare function local:dv( $nit ){
  (: Vector de primos suminsitrdo por la DIAN :)
  let $vector := array { 3, 7, 13, 17, 19, 23, 29, 37, 41, 43, 47, 53, 59, 67, 71 }
  
  let $base := string-to-codepoints('0')
  
  let $digitos := string-to-codepoints( normalize-space($nit) )
  
  (: Suma los productos de cada digito por la posicion correcpondiente en el vetor de primos :)
  let $acumulador := sum( 
    for $d at $contador in $digitos  
      let $temp := $d - $base
      return $temp * $vector( count($digitos)-$contador+1 )
  )
  
  (: El DV es el reduo de dividir por 11 :)
  let $residuo := $acumulador mod 11
  
  return if($residuo > 1 ) then 11 - $residuo else $residuo 
};

(: Retorna la fecha en el formato sin separadores usado para el QR:)
declare function local:shortdate($d){
  substring( $d,1,4) || substring( $d,6,2) || substring( $d,9,2) 
};

(: Retorna la parte fecha de una cadena de fecha complete :)
declare function local:date($d){
  substring( $d,1,10)
};

(: Retorna solo la hora de una cadena de fecha completa :)
declare function local:time($d){
  substring( $d,12,20)
};

(: Representa un numero grande en formato admisible por la DIAN :)
declare function local:formato-numero($n){
   format-number(xs:decimal($n),'0.00')
};

declare function local:numero($n){
   xs:decimal($n)
};


declare function local:read-ini( $path ){
   let $txt := file:read-text-lines($path)
   let $m := for $line in $txt 
   return map:entry( substring-before($line,"="), substring-after($line,"=")  )
   return map:merge($m)
};

declare function local:upd-uuid( $doc, $swid, $uuid, $pruebas)
{
  copy $new := $doc
  modify ( 
    replace value of node $new/cbc:UUID with $uuid ,
    replace value of node $new//*:DianExtensions/*:SoftwareSecurityCode with $swid,
	 replace value of node $new//*:DianExtensions/*:QRCode with "https://catalogo-vpfe" || (if( $pruebas ) then "-hab" else "") || ".dian.gov.co/document/searchqr?documentkey=" || $uuid 
 	)
  return $new  
};

(: ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ 

                           ▄▄             
                           ██             
                                          
▀████████▄█████▄  ▄█▀██▄ ▀███ ▀████████▄  
  ██    ██    ██ ██   ██   ██   ██    ██  
  ██    ██    ██  ▄█████   ██   ██    ██  
  ██    ██    ██ ██   ██   ██   ██    ██  
▄████  ████  ████▄████▀██▄████▄████  ████▄
                                          
                                          

~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~:)

let $cfg := json:parse( $config-cnt, $jsonopt )


let $i := json:parse($data, $jsonopt )

(: Archivo de configuración :)

(: Variables del documento :)
let $currency := "COP"

let $date-factura := substring( string( current-date() ), 1, 10)   (:  $i("date") :)
(: let $due-factura := concat($i("due_year"),'-',$i("due_month"),'-',$i("due_day")) :)
(: Periodo que se está facturando  :)
let $invoice-period-start := $cfg("AuthorizationPeriod")("StartDate")
let $invoice-period-end := (xs:date(local:date( $invoice-period-start)) + xs:yearMonthDuration("P18M"))

let $testing := trace( if ( $ProfileExecutionID ="2") then true() else false() , "testing" )

let $test-res := 
	<resolucion xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" xmlns:ds="http://www.w3.org/2000/09/xmldsig#" xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" xmlns:sts="dian:gov:co:facturaelectronica:Structures-2-1" xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2 http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-Invoice-2.1.xsd">
		<nr>18760000001</nr>
		<prefix>SETP</prefix>
		<from>990000000</from>
		<to>995000000</to>
		<start-date>2019-01-19</start-date>
		<finish-date>2030-01-19</finish-date>
		<key>fc8eac422eba16e22ffd8c6f94b3f40a6e38162c</key>
	</resolucion>

let $resoluciones := json-doc( concat( "..\..\config\", $config, "\resolucion.json") )
(:~ let $cfg := json-doc("..\config\config.json") ~:)

let $resolucion := for $index in (1 to array:size($resoluciones("ResponseList"))) 
					return if( starts-with( $numerodian, $resoluciones("ResponseList")($index)("Prefix") )  ) then
						(<resolucion xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" xmlns:ds="http://www.w3.org/2000/09/xmldsig#" xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" xmlns:sts="dian:gov:co:facturaelectronica:Structures-2-1" xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2 http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-Invoice-2.1.xsd">
							<nr>{  $resoluciones("ResponseList")($index)("ResolutionNumber") }</nr>
							<prefix>{  $resoluciones("ResponseList")($index)("Prefix") }</prefix>
							<from>{format-number($resoluciones("ResponseList")($index)("FromNumber") ,"#")}</from>
							<to>{format-number($resoluciones("ResponseList")($index)("ToNumber"),"#")}</to>
							<start-date>{$resoluciones("ResponseList")($index)("ValidDateFrom")}</start-date>
							<finish-date>{$resoluciones("ResponseList")($index)("ValidDateTo")}</finish-date>
							<key>{$resoluciones("ResponseList")($index)("TechnicalKey")}</key>
						</resolucion>)
					else
						()
            
let $resolucion := if( $testing ) then $test-res else $resolucion

let $_r := trace($resolucion)

let $prefijo := if ($testing ) then "SETP"  else $resolucion//prefix/string()             
let $numerodian := if( $testing ) then $prefijo || "990" || substring("00000"||$numerodian, string-length($numerodian) ) else $numerodian

  (: 
  ******************************************************************
  
  InvoiceLines 
  
  ******************************************************************
  :)          

  let $lines := 
  for $d at $p in (for $a in array:flatten( $i("items") ) where $a("description") != ""  and number($a("amount_before_tax")) != 0   return $a) return
 <cac:InvoiceLine>
		<cbc:ID>{ $p }</cbc:ID>
		<cbc:Note>{ $d("description") }</cbc:Note>
		<cbc:InvoicedQuantity unitCode="EA">{ $d("quantity") }</cbc:InvoicedQuantity>
		<cbc:LineExtensionAmount currencyID="{ $currency }">{local:formato-numero($d("amount_before_tax"))}</cbc:LineExtensionAmount>
		{if (number($d("amount_before_tax")) = 0) then (
				<cac:PricingReference>
         <cac:AlternativeConditionPrice>
            <cbc:PriceAmount currencyID="COP">1</cbc:PriceAmount>
            <cbc:PriceTypeCode>01</cbc:PriceTypeCode>
            <cbc:PriceType>Articulo Informativo</cbc:PriceType>
         </cac:AlternativeConditionPrice>
      </cac:PricingReference>)
				else()}
		{
      
      if (xs:decimal($d("discount")) != 0) then  
    
			<cac:AllowanceCharge>
         <cbc:ID>2</cbc:ID>
        <cbc:ChargeIndicator>false</cbc:ChargeIndicator>
        
        <cbc:AllowanceChargeReasonCode>00</cbc:AllowanceChargeReasonCode>
        
        <cbc:AllowanceChargeReason>Descuento</cbc:AllowanceChargeReason>
 
 <cbc:MultiplierFactorNumeric>{ format-number( xs:decimal(  $d("discount" ) ) div (xs:decimal($d("amount_before_tax"))+xs:decimal($d("discount")) * 100 ), "0.0000" ) }</cbc:MultiplierFactorNumeric>
         
				<cbc:Amount currencyID="COP">{ local:formato-numero( $d("discount") )}</cbc:Amount>
				<cbc:BaseAmount currencyID="COP">{ local:formato-numero(xs:decimal($d("amount_before_tax"))+xs:decimal($d("discount")) ) }</cbc:BaseAmount>
			</cac:AllowanceCharge>
		  
				else()
     } 
		{
      
      for $t in array:flatten( $d("taxes") )
        let $impuesto := if( xs:boolean($t("fixed"))  = true() ) then 
          xs:decimal($t("tax"))
        else
          xs:decimal( $t("base") ) * xs:decimal($t("percent")) div 100.00 
       return      
      (: Calculo de Impuestos :)     
			<cac:TaxTotal>
        {
          (: if( $t("fixed") ) then () else :) }
          <cbc:TaxAmount currencyID="{ $currency }">{local:formato-numero($impuesto) }</cbc:TaxAmount>
        
        <cac:TaxSubtotal>
         { if( xs:boolean( $t("fixed") ) = true() ) then () else
             <cbc:TaxableAmount currencyID="{ $currency }">{local:formato-numero(xs:decimal($t("base")))}</cbc:TaxableAmount> }
        <cbc:TaxAmount currencyID="{ $currency }">{local:formato-numero($impuesto) }</cbc:TaxAmount>
        <cac:TaxCategory>
        { if( xs:boolean($t("fixed") ) = true() ) then 
          (
<cbc:BaseUnitMeasure unitCode="94">{ local:formato-numero( $d("quantity") ) }</cbc:BaseUnitMeasure>,
<cbc:PerUnitAmount currencyID="{ $currency }">{local:formato-numero(  $t("percent") )}</cbc:PerUnitAmount>            
          )
        
          else
          <cbc:Percent>{local:formato-numero($t("percent"))}</cbc:Percent>
        }
        <cac:TaxScheme>
          <cbc:ID>{ $t("scheme") }</cbc:ID>
          <cbc:Name>{$t("name")}</cbc:Name>
        </cac:TaxScheme>
        </cac:TaxCategory>
      </cac:TaxSubtotal>
		</cac:TaxTotal> 
  
}

    		<cac:Item>
			<cbc:Description>{ $d("description")  }</cbc:Description>
      
      <cac:SellersItemIdentification>
        <cbc:ID>{ $d("code")  }</cbc:ID> 
      </cac:SellersItemIdentification>
      
      <cac:StandardItemIdentification>
       <cbc:ID schemeID="999">{ $d("code") }</cbc:ID>
      </cac:StandardItemIdentification>
		</cac:Item>
		<cac:Price>
			<cbc:PriceAmount currencyID="{ $currency }">{local:formato-numero($d("amount_unitary"))}</cbc:PriceAmount>
			<cbc:BaseQuantity unitCode="94">{ $d("quantity") }</cbc:BaseQuantity>
		</cac:Price>

	</cac:InvoiceLine>

let $result :=
<Invoice 
xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" xmlns:ds="http://www.w3.org/2000/09/xmldsig#" xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" xmlns:sts="dian:gov:co:facturaelectronica:Structures-2-1" xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2 http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-Invoice-2.1.xsd"  >
	<ext:UBLExtensions>

		<ext:UBLExtension>
			<ext:ExtensionContent>
				<sts:DianExtensions>
					<sts:InvoiceControl>
						<sts:InvoiceAuthorization>{ $resolucion/nr/text() }</sts:InvoiceAuthorization>
						<sts:AuthorizationPeriod>
							<cbc:StartDate>{$resolucion/start-date/text()}</cbc:StartDate>
							<cbc:EndDate>{$resolucion/finish-date/text()}</cbc:EndDate>
						</sts:AuthorizationPeriod>
						<sts:AuthorizedInvoices>
							<sts:Prefix>{ $prefijo }</sts:Prefix>
							<sts:From>{$resolucion/from/text()}</sts:From>
							<sts:To>{$resolucion/to/text() }</sts:To>
						</sts:AuthorizedInvoices>
					</sts:InvoiceControl>
					<sts:InvoiceSource>
						<cbc:IdentificationCode listAgencyID="6" listAgencyName="United Nations Economic Commission for Europe" listSchemeURI="urn:oasis:names:specification:ubl:codelist:gc:CountryIdentificationCode-2.1">CO</cbc:IdentificationCode>
					</sts:InvoiceSource>
					<sts:SoftwareProvider>
						<sts:ProviderID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="{ local:dv( $cfg('SoftwareProvider')('ProviderID') )}" schemeName="31">{ $cfg("SoftwareProvider")("ProviderID")}</sts:ProviderID>
						<sts:SoftwareID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)">{ $cfg("SoftwareProvider")("SoftwareID")}</sts:SoftwareID>
					</sts:SoftwareProvider>
					<sts:SoftwareSecurityCode schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)">{$SoftwareSecurityCode}</sts:SoftwareSecurityCode>
					<sts:AuthorizationProvider>
						<sts:AuthorizationProviderID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="4" schemeName="31">{ $cfg("AuthorizationProviderID") }</sts:AuthorizationProviderID>
					</sts:AuthorizationProvider>
					<sts:QRCode>NroFactura={$numerodian}
								NitFacturador={$cfg("PartyLegalEntity")("CompanyID")}
								NitAdquiriente={$i("document")}
								FechaFactura={$date-factura }
								ValorTotalFactura={local:formato-numero($i("total_amount"))}
								CUFE={$cufe}
								URL=https://catalogo-vpfe.dian.gov.co/Document/searchqr?documentKey={$cufe}</sts:QRCode>
				</sts:DianExtensions>
			</ext:ExtensionContent>
		</ext:UBLExtension>

		<ext:UBLExtension>
			<ext:ExtensionContent>
			</ext:ExtensionContent>
		</ext:UBLExtension> 
	</ext:UBLExtensions>
	<cbc:UBLVersionID>UBL 2.1</cbc:UBLVersionID>
	{(:Código Valor 10 Estandar * 09 AIU 11 Mandatos:)}
	<cbc:CustomizationID>10</cbc:CustomizationID>
	<cbc:ProfileID>DIAN 2.1: Factura Electrónica de Venta</cbc:ProfileID>
	<cbc:ProfileExecutionID>{ $ProfileExecutionID }</cbc:ProfileExecutionID>
	<cbc:ID>{$numerodian }</cbc:ID>
	<cbc:UUID schemeID="{$ProfileExecutionID }" schemeName="CUFE-SHA384">{$cufe}</cbc:UUID>
	<cbc:IssueDate>{$date-factura}</cbc:IssueDate>
	{ (: <cbc:IssueTime>{ local:time($i("date")) }</cbc:IssueTime> :) }
	<cbc:IssueTime>01:00:00-05:00</cbc:IssueTime>
	<cbc:InvoiceTypeCode>01</cbc:InvoiceTypeCode>
	<cbc:Note>{ $i("notes")  }</cbc:Note>
	<cbc:Note>Facturacion Directa por http://creativosdigitales.co</cbc:Note>
	<cbc:DocumentCurrencyCode listAgencyID="6" listAgencyName="United Nations Economic Commission for Europe" listID="ISO 4217 Alpha">{ $currency }</cbc:DocumentCurrencyCode>
	<cbc:LineCountNumeric>{ count( $lines ) }</cbc:LineCountNumeric>
	<cac:OrderReference>
   		<cbc:ID>{$i("order")}</cbc:ID>
	</cac:OrderReference>
	<cac:AccountingSupplierParty>
		<cbc:AdditionalAccountID>1</cbc:AdditionalAccountID>
		<cac:Party>
			<cac:PartyName>
				<cbc:Name>{ $cfg("PartyName") }</cbc:Name>
			</cac:PartyName>
			<cac:PhysicalLocation>
				<cac:Address>
					<cbc:ID> {$cfg("RegistrationAddress")("CountrySubentityCode")}</cbc:ID>
					<cbc:CityName>{$cfg("Address")("CityName")}</cbc:CityName>
					<cbc:CountrySubentity>{$cfg("Address")("CountrySubentity")}</cbc:CountrySubentity>
					<cbc:CountrySubentityCode>{substring($cfg("Address")("CountrySubentityCode"),1,2)}</cbc:CountrySubentityCode>
					<cac:AddressLine>
						<cbc:Line>{$cfg("Address")("AddressLine")}</cbc:Line>
					</cac:AddressLine>
					<cac:Country>
						<cbc:IdentificationCode>{$cfg("Address")("Country")("IdentificationCode")}</cbc:IdentificationCode>
						<cbc:Name languageID="es">{$cfg("Address")("Country")("Name")}</cbc:Name>
					</cac:Country>
				</cac:Address>
			</cac:PhysicalLocation>
			<cac:PartyTaxScheme>
				<cbc:RegistrationName>{ $cfg("PartyTaxScheme")("RegistrationName") }</cbc:RegistrationName>
				<cbc:CompanyID schemeAgencyID="195" 
            schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" 
            schemeID="{ local:dv(  $cfg('PartyTaxScheme')('CompanyID')  ) }" 
            schemeName="31">{ $cfg("PartyTaxScheme")("CompanyID") }</cbc:CompanyID>
         { (: listName="{ $cfg('PartyTaxScheme')('listName') }" :) }
				<cbc:TaxLevelCode >{ $cfg("PartyTaxScheme")("TaxLevelCode") }</cbc:TaxLevelCode>
				<cac:RegistrationAddress>
					<cbc:ID>{ $cfg("RegistrationAddress")("CountrySubentityCode") }</cbc:ID>
					<cbc:CityName>{ $cfg("RegistrationAddress")("CityName") }</cbc:CityName>
					<cbc:CountrySubentity>{ $cfg("RegistrationAddress")("CountrySubentity") }</cbc:CountrySubentity>
					<cbc:CountrySubentityCode>{substring($cfg("Address")("CountrySubentityCode"),1,2)}</cbc:CountrySubentityCode>
					<cac:AddressLine>
						<cbc:Line>{ $cfg("RegistrationAddress")("AddressLine") }</cbc:Line>
					</cac:AddressLine>
					<cac:Country>
						<cbc:IdentificationCode>{ $cfg("RegistrationAddress")("Country")("IdentificationCode") }</cbc:IdentificationCode>
						<cbc:Name languageID="es">{ $cfg("RegistrationAddress")("Country")("Name") }</cbc:Name>
					</cac:Country>
				</cac:RegistrationAddress>
{
				<cac:TaxScheme>
					<cbc:ID>{ if( $cfg("PartyTaxScheme")("TaxScheme") = 'ZZ' ) then 'ZZ' else '01' }</cbc:ID>
					<cbc:Name>{ if( $cfg("PartyTaxScheme")("TaxScheme") = 'ZZ' ) then 'No aplica' else 'IVA' }</cbc:Name>
				</cac:TaxScheme>
}      
			</cac:PartyTaxScheme>
			<cac:PartyLegalEntity>
				<cbc:RegistrationName>{ $cfg("PartyLegalEntity")("RegistrationName") }</cbc:RegistrationName>
				<cbc:CompanyID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="{ local:dv( $cfg('PartyLegalEntity')('CompanyID') ) }" schemeName="31">{ $cfg("PartyLegalEntity")("CompanyID") }</cbc:CompanyID>
			  
       <cac:CorporateRegistrationScheme>
         <cbc:ID>{ $prefijo }</cbc:ID>
         <cbc:Name>{  $cfg("PartyLegalEntity")("CorporateRegistrationScheme") }</cbc:Name>
       </cac:CorporateRegistrationScheme>
       
      </cac:PartyLegalEntity>
			<cac:Contact>
				<cbc:Name>{ $cfg("Contact")("Name") }</cbc:Name>
				<cbc:Telephone>{ $cfg("Contact")("Telephone") }</cbc:Telephone>
				<cbc:ElectronicMail>{ $cfg("Contact")("ElectronicMail") }</cbc:ElectronicMail>
			</cac:Contact>
		</cac:Party>
	</cac:AccountingSupplierParty>
  
  
  
	<cac:AccountingCustomerParty>
		<cbc:AdditionalAccountID schemeAgencyID="195">{
      		if ( string($i('type_document'))='31') then '1' else '2'
    }	</cbc:AdditionalAccountID>
		<cac:Party>
			<cac:PartyIdentification >
					<cbc:ID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeName="{ ($i('type_document'))}"   schemeID="{ local:dv( $i('document') ) }"  >{$i("person_name")}</cbc:ID> 
			</cac:PartyIdentification>               
			<cac:PartyName>
				<cbc:Name>{$i("person_name")}</cbc:Name>
			</cac:PartyName>

    {
		if ( exists($i("city_code")) and string($i("city_code")) != "" and $i("city") ) then
    		<cac:PhysicalLocation>
				<cac:Address>
						<cbc:ID>{ $i("city_code")}</cbc:ID>
						<cbc:CityName>{ $i("city")}</cbc:CityName>
						<cbc:CountrySubentity>{ $i("state") }</cbc:CountrySubentity>
						<cbc:CountrySubentityCode>{ $i("state_code") }</cbc:CountrySubentityCode>
						<cac:AddressLine>
							<cbc:Line>{ $i("person_address") }</cbc:Line>
						</cac:AddressLine>
						<cac:Country>
							<cbc:IdentificationCode>{ if( string( $i("country_code") ) != "") then $i("country_code") else "CO" }</cbc:IdentificationCode>
							<cbc:Name languageID="es">{ if( string( $i("country_code") ) != "") then $i("country_code") else "Colombia" }</cbc:Name>
						</cac:Country>
				</cac:Address>
			</cac:PhysicalLocation>
      else ()
  }
         <cac:PartyTaxScheme>
			      <cbc:RegistrationName>{$i("person_name")}</cbc:RegistrationName> 
            <cbc:CompanyID schemeID="{ local:dv( $i("document") ) }" schemeName="{($i('type_document'))}" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeAgencyID="195">{$i("document")}</cbc:CompanyID>
            <cbc:TaxLevelCode >R-99-PN</cbc:TaxLevelCode> { (: if ($i('type_document')='NIT') then 'R-99-PJ' else '' :) }
           <cac:TaxScheme>
              <cbc:ID>ZZ</cbc:ID>
              <cbc:Name>No aplica</cbc:Name>
           </cac:TaxScheme>
         </cac:PartyTaxScheme>
         <cac:PartyLegalEntity>
				<cbc:RegistrationName>{$i("person_name")}</cbc:RegistrationName>
				<cbc:CompanyID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="{ local:dv( $i("document") ) }" schemeName="{ $i('type_document') }">{$i("document")}</cbc:CompanyID>
			</cac:PartyLegalEntity>
			<cac:Contact>
				<cbc:Name>{ $i("person_name") }</cbc:Name>
				<cbc:Telephone>{ $i("person_phone") }</cbc:Telephone>
				<cbc:ElectronicMail>{  $i("email") }</cbc:ElectronicMail>
			</cac:Contact>
		</cac:Party>   
	</cac:AccountingCustomerParty>

	<cac:PaymentMeans>
		<cbc:ID>{ 
    (: Pago de Contado :)  
    "1"
}</cbc:ID>
		<cbc:PaymentMeansCode>{ 
    (: *TBD* Medio de Pago, por ahora Debito ACH :)  
    "3"
}</cbc:PaymentMeansCode>
		{(: <cbc:PaymentDueDate>{$due-factura }</cbc:PaymentDueDate> :)}
	</cac:PaymentMeans>

  { (: <cac:PrepaidPayment>
  <cbc:PaidAmount currencyID="{ $currency }">{ $i("total_patient") }</cbc:PaidAmount> 
  <cbc:InstructionID>Copago Paciente</cbc:InstructionID> 
  </cac:PrepaidPayment> :) }
	{  
		if(string($i("tip")) != "" and number($i("tip")) > 0 ) then 
    
      <cac:AllowanceCharge>
        <cbc:ID>1</cbc:ID>
        <cbc:ChargeIndicator>true</cbc:ChargeIndicator>
        <cbc:AllowanceChargeReasonCode>01</cbc:AllowanceChargeReasonCode>
        <cbc:AllowanceChargeReason>Propina</cbc:AllowanceChargeReason>
        <cbc:MultiplierFactorNumeric>{xs:decimal( $i("tip") ) div xs:decimal( $i("subtotal") ) * 100  }</cbc:MultiplierFactorNumeric>
        <cbc:Amount currencyID="{ $currency }">{local:formato-numero($i("tip"))}</cbc:Amount>
        <cbc:BaseAmount currencyID="{ $currency }">{local:formato-numero($i("subtotal"))}</cbc:BaseAmount>
      </cac:AllowanceCharge>
		 else () 
  }
  
  {
    (: 
    
    Total Descuentos 
    
    :)
    
    
       
	}
  
	{
    crd:taxtotals( $lines ) 
  }

  <cac:LegalMonetaryTotal>
		<cbc:LineExtensionAmount currencyID="{ $currency }">{local:formato-numero(xs:decimal($i("subtotal")))}</cbc:LineExtensionAmount>
		<cbc:TaxExclusiveAmount currencyID="{ $currency }"> {local:formato-numero(xs:decimal($i("subtotal")))}</cbc:TaxExclusiveAmount>		
		{
			if(string($i("tip")) != "") then
			(<cbc:TaxInclusiveAmount currencyID="{ $currency }">{local:formato-numero( xs:decimal($i("total_amount")) - xs:decimal($i("tip")) ) }</cbc:TaxInclusiveAmount>,
			<cbc:ChargeTotalAmount currencyID="{ $currency }">{local:formato-numero($i("tip"))}</cbc:ChargeTotalAmount>)
			else
			<cbc:TaxInclusiveAmount currencyID="{ $currency }">{local:formato-numero($i("total_amount"))}</cbc:TaxInclusiveAmount>

		}
    <cbc:PayableRoundingAmount currencyID="COP">0.00</cbc:PayableRoundingAmount>  
		<cbc:PayableAmount currencyID="{ $currency }">{local:formato-numero($i("total_amount"))}</cbc:PayableAmount>
	</cac:LegalMonetaryTotal>
  
   {

  
   $lines
}
</Invoice>

let $pin := $cfg("SoftwarePIN")
let $technical-key := $resolucion//*:key/string()

let $s :=  dian:semilla-cufe( document { $result }, $technical-key ) 
(: let $s := dian:semilla-radian-cude( $d, $pin ) :)
(: let $s := local:semilla-cuds( $d, $pin ) :)

let $str := string-join($s)
let $_tr := trace( ($str), "semilla : " )

let $uuid :=lower-case( string(xs:hexBinary(hash:hash($str, "SHA-384"))) )
let $_uid := trace( $uuid, "uuid")

let $swid :=  trace( dian:securitycode( $cfg("SoftwareProvider")("SoftwareID"), $pin, $result/cbc:ID ) , "swid -> " ) 

let $listo := local:upd-uuid( $result, $swid, $uuid,  $testing)

(: return $result :)
return $listo