(:

 Creates the JSON response on invoice success or failure 
 
 :)
 
 declare variable $file-path external := "C:\einvoice\files\quantum";
 declare variable $config external := "quantum";
 declare variable $uuid external := "quatum-NCE990000161";

 declare variable $base-url := "http://ec2-3-147-55-166.us-east-2.compute.amazonaws.com";
 
 declare function local:get-errors( $error-file ){
   let $json := json:parse( file:read-text( $error-file ) )
   let $list := tokenize(  $json//* , "&#xD;")
   
   let $_ := trace( $json )
   
   (: Cuando el error es una cadena solita, se agrega a la lista :)
   let $uni-error := if( count( $json//*  = 1) ) then map { "detail":string( $json//*) } else ()
   
    let $errors := array { for $e in $list[ contains(.,"Rechazo:") ]
       return map {
         "status" : substring-before( substring-after( $e, 'Regla: '), ","),
         "detail" : string($e)
       },  $uni-error
     }

   let $warnings := array { for $e in $list[ contains(.,"Notificación:") ]
     return map {
       "status" : substring-before( substring-after( $e, ': '), ","),
       "detail" : string($e)
     }
   }

   return ( map{"errors": ( $errors ), "warnings": $warnings} )
 };
 
 declare function local:get-warnings( $dian-file ){
   if( file:exists($dian-file) ) then
     let $dian := doc( $dian-file )
     let $r := for $line in $dian//*:LineResponse
       
       return map {
       "status" : $line//*:ResponseCode/string(),
       "detail" : $line//*:Description/string()         
         
       }
       return ( map{ "errors": array {}, "warnings": array { $r }} )
        
       (: return $dian//*:LineResponse :)
       (: return map:merge( $r ) :)
   else
     ()
 };
 
 declare function local:get-fails( $fail-file ){
   if ( file:exists($fail-file) ) then 
     let $fail := file:read-text( $fail-file ) 
     return map {  "fail": $fail }
   else
     ()
 };
 
 (:~ Get document number from uuid ~:)
 let $nr  := replace( tokenize( $uuid, "-" )[2], " ", "")
 let $ext :=  if ( file:exists( $file-path || "\" || $nr || ".nc") ) then "nc" else "fe"
 
 let $invoice-file := $file-path || "\" || $nr || "." || $ext
 let $success-file := $file-path || "\" || $nr || ".dian"
 let $error-file   := $file-path || "\" || $nr || ".error"
 let $fail-file    := $file-path || "\" || $nr || ".fail"
 let $offline-file := $file-path || "\" || $nr || ".off"
 
 let $status := if( file:exists($success-file )) then "success" 
  else if( file:exists($offline-file )  ) then
     "offline"
  else if( file:exists($error-file ) and file:size($error-file ) > 10 ) then
     "error"
  else 
    "fail"
 
 let $fe := if( file:exists($invoice-file) ) then doc($invoice-file) else ()
 let $qr := string($fe/*/*:UBLExtensions/*:UBLExtension/*:ExtensionContent/*:DianExtensions/*:QRCode)

 let $result := if( $status = ( "success", "offline" ) ) then   map {
  "uuid": $uuid,
  "file_type": $ext,
  "number": $nr,
	"status": $status,
	"message": if( $status = "offline" ) then "Documento enviado en modo Contingencia tipo 4" else "Documento aceptado con notificaciones.",
	"data": map {
		"uuid": $uuid,
		"validation_status": "accepted",

    "cufe": $fe/*/*:UUID/string() ,
    "qr": $qr,
    "email" : $fe/*/ *:AccountingCustomerParty/*/*:Contact/*:ElectronicMail/string(),

    "pdf-url" : $base-url || "/api/pdf/" || $config || "/" || $uuid, 	
    "xml-url" : $base-url || "/api/xml/" || $config || "/" || $uuid, 	
    "html-url" : $base-url || "/api/html/" || $config || "/" || $uuid, 	
    "status-url" : $base-url || "/api/user-status/" || $config || "/" || $uuid, 	

    "attached_document": ""  } 
} else map
 {
  "uuid": $uuid,
  "file_type": $ext,
  "number": $nr,
	"status": $status,
	"message": "Validación contiene errores en campos mandatorios.",
	"data": map {
		"uuid": $uuid,
		"validation_status": "rejected"
}
  
  }


let $errors := switch( $status) 
  case "error"  return local:get-errors( $error-file ) 
  case "fail"   return local:get-fails( $fail-file )
  default return local:get-warnings( $success-file ) 



 return json:serialize( map:merge( ($result,$errors) ) )
(: return local:get-warnings( $success-file ) :)