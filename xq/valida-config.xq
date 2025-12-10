declare variable $config external := "";
declare variable $contenido external := "";

declare function local:valida( $cfg ){
    let $model := map {
    "TestID": "",
    "cert-id":"12345678",
    "callback-url": "https://test0.l3afpos.com/api/order/IRS/updatestatus",

    "SoftwareID": "5befa6f6-9bcc-49ec-bb9f-afe38332c4a2",
    "SoftwarePIN": "90086",
    "LegalRepresentID": "71757036",
  
    "PartyTaxScheme": map {
      "RegistrationName": "Creativos Digitales S.A.S.",
      "CompanyID": "900868984",
      "schemeName": "31",
      "listName": "1",
      "TaxLevelCode": "R-99-PN",
	  "TaxScheme" : "ZZ"

    },

    "Address": map {
      "ID": "PRINCIPAL",
      "CityName": "Medellin",
      "CountrySubentity": "Antioquia",
      "CountrySubentityCode": "05001",
      "AddressLine": "Cra 74 52 55",
      "Country": map {
        "IdentificationCode": "CO",
        "Name": "Colombia"
      }
    },
  
    "Contact": map {
      "Telephone": "3221730",
      "Name": "Creativos Digitales S.A.S.",
      "ElectronicMail": "contabilidad@creativosdigitales.co"
    }
  }
  let $reqs := map:keys($model)
  let $actual := map:keys( $cfg )
  
  let $difs := for $e in $reqs return if( $e = $actual ) then () else $e
  
  let $_err := if( empty($difs)) then () else error( QName("crd:error", "invalid-json"), "Some elements are missing in config: " || string-join($difs,",") )
  
  return ()
};

(: Opciones del JSON segun la versión de BaseX :)
declare variable $json-opt := map { 
  "format" : if( starts-with( db:system()/generalinformation/version, "8." ) ) then "map" else "xquery" 
};

let $json := json:parse( $contenido, $json-opt )

let $_ok := local:valida( $json )

let $testing := xs:boolean( lower-case($json("testing") ) )
let $nit     := string( $json("PartyTaxScheme")("CompanyID") )
let $tipoid  := string( $json("PartyTaxScheme")("schemeName") )
let $reg-name    := $json("PartyTaxScheme" )("RegistrationName")
let $branch-name    := $json("Address" )("ID")

let $defaults := map 
{
    "file-path": "..\..\files\"  || $config,
    "cert-path": "certificado.pfx",
    "testing": $testing,
    "InvoiceAuthorization": "18760000001",
    "ClTec": "fc8eac422eba16e22ffd8c6f94b3f40a6e38162c",
    "ProfileExecutionID":  if ( $testing ) then "2" else "1",
    "svc-url": "https://" || (if($testing) then "vpfe-hab" else "vpfe" ) || ".dian.gov.co/WcfDianCustomerServices.svc",

    "smtp-server" : "smtp.stackmail.com",
    "smtp-ssl" : "true", 
    "smtp-port" : "465", 
    "smtp-user" : "facturacion@l3af.chili-system.com", 
    "smtp-pass" : "Al93ff0f9",  
    "smtp-sender" : "facturacion@l3af.chili-system.com",

    "SoftwareProvider": map {
        "ProviderID": $nit,
        "schemeName": $tipoid,
        "SoftwareID": $json("SoftwareID")
    },

    "AuthorizationPeriod": map {
      "StartDate": "2019-01-01",
      "EndDate": "2030-19-01"
    },
  
    "AuthorizedInvoices": map {
      "Prefix": "SETP"
    },
      
    "PartyLegalEntity": map { 
      "RegistrationName": $reg-name,
      "Name": $branch-name,
      "CompanyID": $nit,
      "schemeName": $tipoid
    },
  
    "AuthorizationProviderID": "800197268",
    "PartyName": $branch-name,  
    "RegistrationAddress": $json("Address")
    
  }
  

let $updated := map:merge(  ( $json, $defaults ), map {"duplicates": "use-first"}  )

return json:serialize( $updated )