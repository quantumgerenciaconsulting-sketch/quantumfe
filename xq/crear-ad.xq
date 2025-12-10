declare namespace ext = "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2";
declare namespace cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2";
declare namespace cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"; 
declare namespace fe="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2";

declare variable $ruta-firmado external := ("C:\temp\chili\BL1522.fe");
declare variable $ruta-acuse external := ("C:\temp\chili\BL1522.dian");

declare variable $doc := doc( $ruta-firmado );
declare variable $acuse := doc( $ruta-acuse );

declare option output:cdata-section-elements "cbc:Description";

(: Se requiere este truco para poer reproducir dentro del CDATA el XML igual al archivo en disco :)
let $docdata := string-join( file:read-text-lines( $ruta-firmado ), "&#x0A;" ) 
let $respdata := string-join( file:read-text-lines( $ruta-acuse ), "&#x0A;" ) 

(: let $docdata := bin:decode-string( file:read-binary( $ruta-firmado ) )

let $respdata := bin:decode-string( file:read-binary( $ruta-acuse ) ) :) 

let $r :=

<AttachedDocument xmlns="urn:oasis:names:specification:ubl:schema:xsd:AttachedDocument-2" 
 xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2" 
 xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" 
 xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" 
 xmlns:r="urn:oasis:names:specification:ubl:schema:xsd:ApplicationResponse-2" 
 xmlns:ds="http://www.w3.org/2000/09/xmldsig#" 
 xmlns:sts="dian:gov:co:facturaelectronica:Structures-2-1"
 xmlns:fe="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" 
 xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" 
 xmlns:xades141="http://uri.etsi.org/01903/v1.4.1#" 
 xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
 
 	<ext:UBLExtensions>
		<ext:UBLExtension>
			<ext:ExtensionContent>
			</ext:ExtensionContent>
		</ext:UBLExtension> 

		<ext:UBLExtension>
			<ext:ExtensionContent>
				<sts:DianExtensions>
					<sts:InvoiceSource>
						<cbc:IdentificationCode listAgencyID="6" listAgencyName="United Nations Economic Commission for Europe" listSchemeURI="urn:oasis:names:specification:ubl:codelist:gc:CountryIdentificationCode-2.1">CO</cbc:IdentificationCode>
					</sts:InvoiceSource>				
{ $doc/*/ext:UBLExtensions/ext:UBLExtension/ext:ExtensionContent/sts:DianExtensions/sts:SoftwareProvider }
					</sts:DianExtensions>
			</ext:ExtensionContent>
		</ext:UBLExtension>
	</ext:UBLExtensions>
 
    <cbc:UBLVersionID>UBL 2.1</cbc:UBLVersionID>
    <cbc:CustomizationID>Documentos adjuntos</cbc:CustomizationID>
    <cbc:ProfileID>Factura Electrónica de Venta</cbc:ProfileID>
    <cbc:ProfileExecutionID>1</cbc:ProfileExecutionID>
    <cbc:ID>{ random:uuid() }</cbc:ID>
    <cbc:IssueDate>{ current-date() }</cbc:IssueDate>
    <cbc:IssueTime>{ current-time() }</cbc:IssueTime>
    <cbc:DocumentType>Contenedor de Factura Electrónica</cbc:DocumentType>
    <cbc:ParentDocumentID>{ $doc/*/*:ID/string() }</cbc:ParentDocumentID>
    <cac:SenderParty>
        <cac:PartyTaxScheme>
            { 
             $doc/*/*:AccountingSupplierParty/*:Party/*:PartyTaxScheme/( *:RegistrationName, 
               *:CompanyID, 
               *:TaxLevelCode, 
               *:TaxScheme  ) 
            }
        </cac:PartyTaxScheme>
    </cac:SenderParty>
    <cac:ReceiverParty>
        <cac:PartyTaxScheme>
            { 
             $doc/*/*:AccountingCustomerParty/*:Party/*:PartyTaxScheme/( *:RegistrationName, 
               *:CompanyID, 
               *:TaxLevelCode, 
               *:TaxScheme  ) 
            }
        </cac:PartyTaxScheme>
    </cac:ReceiverParty>
    <cac:Attachment>
        <cac:ExternalReference>
            <cbc:MimeCode>text/xml</cbc:MimeCode>
            <cbc:EncodingCode>UTF-8</cbc:EncodingCode>
            <cbc:Description>{ $docdata }</cbc:Description>
        </cac:ExternalReference>
    </cac:Attachment>
    <cac:ParentDocumentLineReference>
        <cbc:LineID>1</cbc:LineID>
        <cac:DocumentReference>
            { $doc/*/*:ID }
            { $doc/*/*:UUID }
            { $doc/*/cbc:IssueDate }
            <cbc:DocumentType>ApplicationResponse</cbc:DocumentType>
            <cac:Attachment>
                <cac:ExternalReference>
                    <cbc:MimeCode>text/xml</cbc:MimeCode>
                    <cbc:EncodingCode>UTF-8</cbc:EncodingCode>
                    <cbc:Description>{ $respdata }</cbc:Description>
                </cac:ExternalReference>
            </cac:Attachment>
            <cac:ResultOfVerification>
                <cbc:ValidatorID>Unidad Especial Dirección de Impuestos y Aduanas Nacionales</cbc:ValidatorID>
                <cbc:ValidationResultCode>{ $acuse/*/*:DocumentResponse/*:Response/*:ResponseCode/string() }</cbc:ValidationResultCode>
                <cbc:ValidationDate>{ $acuse/*/*:IssueDate/string()  }</cbc:ValidationDate>
                <cbc:ValidationTime>{ $acuse/*/*:IssueTime/string()  }</cbc:ValidationTime>
            </cac:ResultOfVerification>
        </cac:DocumentReference>
    </cac:ParentDocumentLineReference>
</AttachedDocument>

(: let $_ := file:write( "c:\temp\siens\salida.xml", $r, map { "cdata-section-elements": "Q{urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2}Description" } ) :)

return $r