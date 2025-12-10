import module namespace crd="urn:crd:fe-util" at "../xq/fe-util.xqm";

(:

  Genera el XML de las Notas Debito o Credito
  
  Depende del campo type en el JSON
  
  Las variables $tipo, $tipodet Determinan los nombres qualificados de los elementos 
  en el XML resultante

  :)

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
declare namespace sts="dian:gov:co:facturaelectronica:Structures-2-1";
declare namespace sts1="http://www.dian.gov.co/contratos/facturaelectronica/v1/Structures";
declare namespace udt="urn:un:unece:uncefact:data:specification:UnqualifiedDataTypesSchemaModule:2" ;
declare namespace xsi="http://www.w3.org/2001/XMLSchema-instance" ;
declare namespace r="http://www.dian.gov.co/servicios/facturaelectronica/ReportarFactura";
declare namespace nc="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2";
declare namespace nd="urn:oasis:names:specification:ubl:schema:xsd:DebitNote-2";

(: declare namespace output = "http://www.w3.org/2010/xslt-xquery-serialization";

declare option output:normalization-form "NFC";
declare option output:method "xml"; :)

declare function local:strip-ns($n as node()) as node() {
  if($n instance of element()) then (
    element { node-name($n) } {
      $n/@*,
      $n/node()/local:strip-ns(.)
    }
  ) else if($n instance of document-node()) then (
    document { local:strip-ns($n/node()) }
  ) else (
    $n
  )
};

(: Por las limitaciones de BaseX 8.6 toca hacerlo con esta funcion para poder cambiar varios nodos :)
declare function local:corregir-zy-total( $xml ){
  copy $f := $xml 
  modify  replace value of node $f/*/cac:TaxTotal/cac:TaxSubtotal[ cac:TaxCategory/cac:TaxScheme/cbc:ID = 'ZY' ]/cac:TaxCategory/cac:TaxScheme/cbc:ID with 'ZZ'
  return $f
};

declare function local:corregir-zy-lineas( $xml ){
  copy $f := $xml 
  modify  replace value of node $f/*/*/cac:TaxTotal/cac:TaxSubtotal[ cac:TaxCategory/cac:TaxScheme/cbc:ID = 'ZY' ]/cac:TaxCategory/cac:TaxScheme/cbc:ID with 'ZZ'
  return $f
};

declare function local:corregir-zy-fac( $xml ){
  copy $f := $xml 
  modify for $e in $f//cac:TaxTotal/cac:TaxSubtotal[ cac:TaxCategory/cac:TaxScheme/cbc:ID = 'ZY' ]/cac:TaxCategory/cac:TaxScheme/cbc:ID return replace value of node $e with 'ZZ'
  return $f
};

declare function local:corregir-tax-level( $xml ){
  copy $f := $xml 
  modify for $e in $f//cbc:TaxLevelCode[ . = 'R-99-PJ' ] return replace value of node $e with 'R-99-PN'
  return $f
};

(: Datos de entrada :)
(: declare variable $data external := file:read-text( "c:\Repos\fe-smartfit\samples\0-2 - export.json"  ); :)
(: XML del docuento que se va anular :)
declare variable $__archivo external := "C:\Users\wd\Downloads\FE888.fe";
(: CUDE ya Calculado :)
declare variable $cude external := "*TBD* CUDE";
(: AMbiente :)
declare variable $ProfileExecutionID external := "1";
(: SecurityCode del Software :)
declare variable $SoftwareSecurityCode external := "*TBD* sec code";
(: Fecha de la nota :)
declare variable $fecha-nota external := substring( string(current-date()), 1, 10 );
(: Numero del nuevo documento :)
declare variable $numerodian external :="";
(: Tipo de DOcumento a Generar C: CreditNote, D: DebitNote :)
declare variable $tiponota external := "C";

declare variable $lleva-referencia external := true();

declare variable $config-cnt external := file:read-text( "C:\Repos\fe-chili-v2\config\config.json" );

let $config := json:parse( $config-cnt, map { "format": "map"} )

let $ambiente := if ( $ProfileExecutionID ="2") then true() else false()

(: XML de la factura :)
let $fact := doc( $__archivo  )
let $i := local:corregir-zy-fac( local:corregir-tax-level( $fact ) )

let $acuse := try { doc( replace( $__archivo , ".fe", ".dian" ) ) } catch * {}

(: Archivo de configuración :)

(: Variables del documento :)
let $currency := $i/*/cbc:DocumentCurrencyCode
let $date-factura := $fecha-nota
let $due-factura := $fecha-nota

(: Periodo que se está facturando  :)

let $db := () (: db:open("fe-historia-saramed") :)
let $factura :=  $i/*/cbc:ID

let $nro := $numerodian
(: Obtiene el prefijo del numerodian :)
let $prefijo := replace( $numerodian, '[0-9]', '' )

(: Si la factura tiene más de 30 días, se envía la nota sin referencia :)
let $enviar-referencia := $lleva-referencia and xs:boolean( days-from-duration( (xs:date(current-date())) - (xs:date($i/*/*:IssueDate)) ) < 30 )

let $tipo := if($tiponota = 'C' ) then
       fn:QName("urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2",  "CreditNote") 
    else 
       fn:QName("urn:oasis:names:specification:ubl:schema:xsd:DebitNote-2",  "DebitNote")
       
let $tipodet := if($tiponota = 'C' ) then
      fn:QName("urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",  "cbc:CreditNoteLine")
    else
      fn:QName("urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",  "cbc:DebitNoteLine")
    
let $tipocant := if($tiponota = 'C' ) then
      fn:QName("urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2",  "cbc:CreditedQuantity")
    else
      fn:QName("urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2",  "cbc:DebitedQuantity")

let $result := 
<RootNode xmlns="" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" 
xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" 
xmlns:ds="http://www.w3.org/2000/09/xmldsig#" 
xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2"
xmlns:sts1="http://www.dian.gov.co/contratos/facturaelectronica/v1/Structures" 
xmlns:sts="dian:gov:co:facturaelectronica:Structures-2-1"
xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" 
xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" 
xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
 xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2    http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-CreditNote-2.1.xsd">
	<ext:UBLExtensions>
		<ext:UBLExtension>
			<ext:ExtensionContent>
				<sts1:DianExtensions>
					<sts1:InvoiceSource>
						<cbc:IdentificationCode listAgencyID="6" listAgencyName="United Nations Economic Commission for Europe" listSchemeURI="urn:oasis:names:specification:ubl:codelist:gc:CountryIdentificationCode-2.1">CO</cbc:IdentificationCode>
					</sts1:InvoiceSource>
					<sts1:SoftwareProvider>
						<sts1:ProviderID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="{ crd:dv( $config('SoftwareProvider')('ProviderID') )}" schemeName="31">{ $config("SoftwareProvider")("ProviderID")}</sts1:ProviderID>
						<sts1:SoftwareID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)">{ $config("SoftwareProvider")("SoftwareID")}</sts1:SoftwareID>
					</sts1:SoftwareProvider>
					<sts1:SoftwareSecurityCode schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)">{$SoftwareSecurityCode}</sts1:SoftwareSecurityCode>
					<sts1:AuthorizationProvider>
						<sts1:AuthorizationProviderID schemeAgencyID="195" schemeAgencyName="CO, DIAN (Dirección de Impuestos y Aduanas Nacionales)" schemeID="4" schemeName="31">{ $config("AuthorizationProviderID") }</sts1:AuthorizationProviderID>
					</sts1:AuthorizationProvider>
					<sts1:QRCode>NroDocumento={$nro}
NitFacturador={$config("PartyLegalEntity")("CompanyID")}
NitAdquiriente={$i/*/cac:AccountingCustomerParty/cac:Party/cac:PartyLegalEntity/cbc:CompanyID/string() }
FechaFactura={ $date-factura }
ValorTotalFactura={ $i/*/cac:LegalMonetaryTotal/cbc:PayableAmount/string() }
CUDE={$cude}
URL=https://catalogo-vpfe.dian.gov.co/Document/searchqr?documentKey={$cude}</sts1:QRCode>
				</sts1:DianExtensions>
			</ext:ExtensionContent>
		</ext:UBLExtension>
    
    
		 <ext:UBLExtension>
			<ext:ExtensionContent>
			</ext:ExtensionContent>
		</ext:UBLExtension> 
  
    
	</ext:UBLExtensions>
	<cbc:UBLVersionID>UBL 2.1</cbc:UBLVersionID>
	{(:Código Valor 10 Estandar * 09 AIU 11 Mandatos:)}
	<cbc:CustomizationID>{if ( $enviar-referencia ) then 20 else 22 }</cbc:CustomizationID>
	<cbc:ProfileID>{
    if( $tiponota = 'C' ) then     
      "DIAN 2.1: Nota Crédito de Factura Electrónica de Venta"
    else
      "DIAN 2.1: Nota Débito de Factura Electrónica de Venta"
}</cbc:ProfileID>
	<cbc:ProfileExecutionID>{$ProfileExecutionID}</cbc:ProfileExecutionID>
	<cbc:ID>{$nro }</cbc:ID>
	<cbc:UUID schemeID="{$ProfileExecutionID}" schemeName="CUDE-SHA384">{$cude}</cbc:UUID>
	<cbc:IssueDate>{  $date-factura }</cbc:IssueDate>
	<cbc:IssueTime>11:00:00-05:00</cbc:IssueTime>
  {

        (: Arma el  segun el tipo de documento que s ele está haciendo la nota :)
        switch ( $tiponota )
          case 'D' return ()
          default return element cbc:CreditNoteTypeCode { 91 }
    
  }
	<cbc:Note>Anula factura { $i/*/cbc:ID/string() } de { $acuse/*/cbc:IssueDate/string() }</cbc:Note>
	<cbc:Note>Facturacion Directa por http://creativosdigitales.co</cbc:Note>
	{ $i/*/cbc:DocumentCurrencyCode }
	{ element cbc:LineCountNumeric { count( for $d in ($i/*/cac:InvoiceLine,$i/*/cac:CreditNoteLine,$i/*/cac:DebitNoteLine) where $d/cbc:LineExtensionAmount/number() != 0 return $d ) } }

	<cac:InvoicePeriod>
		<cbc:StartDate>{ $i/*/*:IssueDate/text() }</cbc:StartDate>
		<cbc:StartTime>00:00:00-05:00</cbc:StartTime>
		<cbc:EndDate>{ $i/*/*:IssueDate/text() }</cbc:EndDate>
		<cbc:EndTime>23:59:00-05:00</cbc:EndTime>
	</cac:InvoicePeriod>
  
{ if ( $enviar-referencia ) then
    let $desc := map {
      1	: "Devolución parcial de los bienes y/o no aceptación parcial del servicio",
      2	: "Anulación de factura electrónica",
      3	: "Rebaja  o descuento parcial o total",
      4	: "Ajuste de precio",
      5	: "Descuento comercial por pronto pag",
      6	: "Descuento comercial por volumen de venta"
    }
    let $tipo := if( $tiponota = 'C') then 2 else 4 
    return
     <cac:DiscrepancyResponse>
        <cbc:ReferenceID>{$i/*/cbc:ID/string() }</cbc:ReferenceID>
        <cbc:ResponseCode>{ $tipo  }</cbc:ResponseCode>
        <cbc:Description>{ $desc($tipo) }</cbc:Description>
    </cac:DiscrepancyResponse> 
  else ()
  }
  { if ( $enviar-referencia ) then
    <cac:BillingReference>{
        (: Arma el docuemnt reference segun el tipo de documento que s ele está haciendo la nota :)
        let $responseref :=if( empty( $acuse/*/*:DocumentResponse/*:DocumentReference) ) then $fact/*
            else $acuse/*/*:DocumentResponse/*:DocumentReference
        (:~ let $_rref := trace( $responseref, "responseref: ") ~:)
        let $datos := ( $responseref/cbc:ID, $responseref/cbc:UUID , $acuse/*/cbc:IssueDate )
        return switch ( $i/*/name() )
          case 'DebitNote' return element cac:DebitNoteDocumentReference { $datos }
          case 'CreditNote' return element cac:CreditNoteDocumentReference { $datos }
          default return element cac:InvoiceDocumentReference { $datos }
      }
    </cac:BillingReference>
    else ()
    }
    
   	<cac:AccountingSupplierParty>
     {
       $i/*/cac:AccountingSupplierParty/cbc:AdditionalAccountID  }
	
		<cac:Party> 
    {
      
       $i/*/cac:AccountingSupplierParty/cac:Party/cac:PartyName   ,
       $i/*/cac:AccountingSupplierParty/cac:Party/cac:PhysicalLocation   ,
       $i/*/cac:AccountingSupplierParty/cac:Party/cac:PartyTaxScheme   ,
       <cac:PartyLegalEntity>
       {
          $i/*/cac:AccountingSupplierParty/cac:Party/cac:PartyLegalEntity/cbc:RegistrationName,
           $i/*/cac:AccountingSupplierParty/cac:Party/cac:PartyLegalEntity/cbc:CompanyID
       }
			  
       <cac:CorporateRegistrationScheme>
         <cbc:ID>{ $prefijo }</cbc:ID>
         { $i/*/cac:AccountingSupplierParty/cac:Party/cac:PartyLegalEntity/cac:CorporateRegistrationScheme/cbc:Name }
       </cac:CorporateRegistrationScheme>
       
      </cac:PartyLegalEntity>  ,
      
       $i/*/cac:AccountingSupplierParty/cac:Party/cac:Contact   

     
    }

		</cac:Party>
	</cac:AccountingSupplierParty>
   
   
	 { $i/*/cac:AccountingCustomerParty }
   {
     if( $tiponota = 'C' ) then 
      ()
    else
      $i/*/cac:AllowanceCharge
   }
   { $i/*/cac:PaymentMeans }
   { if( $tiponota = 'C' ) then 
      $i/*/cac:AllowanceCharge 
    else()
   }
	 {
     
    
let $lines :=
  for $d at $p in ($i/*/cac:InvoiceLine,$i/*/cac:CreditNoteLine,$i/*/cac:DebitNoteLine) where $d/cbc:LineExtensionAmount/number() != 0
   let $det :=
  <cac:Line>
		<cbc:ID>{ $p }</cbc:ID>
    { $d/cbc:Note }
    {
      (: Arma el elemento Credited o Debited Queantity segun el tipo de documento :)
      let $q := ($d/cbc:InvoicedQuantity,$d/cbc:CreditedQuantity, $d/cbc:DebitedQuantity)
      return element {$tipocant}  { 
        attribute unitCode { $q/@*:unitCode/string() },  
        $q/text()  }
      
    }
		{ $d/cbc:LineExtensionAmount }
		{ $d/cbc:FreeOfChargeIndicator}
		{ $d/cac:TaxTotal }
    { $d/cac:Item }
		{ $d/cac:Price}

	</cac:Line>
  return 
    if( $tiponota = 'C' ) then 
      <cac:CreditNoteLine>{ ( $det/@*, $det/* ) }</cac:CreditNoteLine>
    else
      <cac:DebitNoteLine>{ ( $det/@*, $det/* )  }</cac:DebitNoteLine> 
           
  return (           
      crd:taxtotals( $lines ),
   
     if( $tiponota = 'C' ) then 
      $i/*/cac:LegalMonetaryTotal
    else
      <cac:RequestedMonetaryTotal>
        {$i/*/cac:LegalMonetaryTotal/*}
      </cac:RequestedMonetaryTotal>,    
      
      $lines      
    )
  }

</RootNode>

(: Arma el nombre del elemento raiz a partir de lo que haya en la variable $tipo :)
(: return  
element { $tipo } { ( 
  $result/@*, $result/* 
)  } :) 

let $r := if( $tiponota = 'C' ) then 
      <CreditNote xmlns="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" xmlns:ds="http://www.w3.org/2000/09/xmldsig#" xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" xmlns:sts="http://www.dian.gov.co/contratos/facturaelectronica/v1/Structures" xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2    http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-CreditNote-2.1.xsd">
      { ( 
        $result/* 
      )  } 
      </CreditNote>
    else
    <DebitNote xmlns="urn:oasis:names:specification:ubl:schema:xsd:DebitNote-2" xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" xmlns:ds="http://www.w3.org/2000/09/xmldsig#" xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" xmlns:sts="http://www.dian.gov.co/contratos/facturaelectronica/v1/Structures" xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="urn:oasis:names:specification:ubl:schema:xsd:DebitNote-2    http://docs.oasis-open.org/ubl/os-UBL-2.1/xsd/maindoc/UBL-DebitNote-2.1.xsd">
    { ( 
        $result/* 
      )  } 
    </DebitNote>
return $r