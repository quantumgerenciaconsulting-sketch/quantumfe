declare namespace fe="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2";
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

declare variable $xml external := doc("C:\Users\William\Desktop\emy10081.xml");

let $fe := $xml

let $semilla := map{ 
  "NumFac": $fe/fe:Invoice/cbc:ID/string() ,
  "FecFac": $fe/fe:Invoice/cbc:IssueDate/string() ,
  "HorFac": $fe/fe:Invoice/cbc:IssueTime/string() ,
  "ValFac": $fe/fe:Invoice/cac:LegalMonetaryTotal/cbc:LineExtensionAmount/string() ,
  "CodImp1": '01' ,
  "ValImp1": format-number( sum($fe/fe:Invoice/cac:TaxTotal[ cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID = '01' ]/cbc:TaxAmount), "0.00" ),
  "CodImp2": '04', 
  "ValImp2":  format-number( sum( $fe/fe:Invoice/cac:TaxTotal[ cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID = '04' ]/cbc:TaxAmount ), "0.00") ,
  "CodImp3": '03', 
  "ValImp3": format-number( sum($fe/fe:Invoice/cac:TaxTotal[cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID = '03']/cbc:TaxAmount ), "0.00" ) ,
  "ValTot": $fe/fe:Invoice/cac:LegalMonetaryTotal/cbc:PayableAmount/string() ,
  "NitOfe": $fe/fe:Invoice/ cac:AccountingSupplierParty/cac:Party/cac:PartyTaxScheme/cbc:CompanyID/string() ,
  "NumAdq": $fe/fe:Invoice/ cac:AccountingCustomerParty/cac:Party/cac:PartyTaxScheme/cbc:CompanyID/string() ,
  "Ambiente": $fe/fe:Invoice/cbc:ProfileExecutionID/string()  
}

return json:serialize( $semilla )