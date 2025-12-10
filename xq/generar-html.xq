import module namespace motor = 'http://creativosdigitales.co/paradigma' at '..\xq\paradigma.xqm';
import module namespace html="crd:fe:html" at '..\xq\html.xqm';

declare variable $ruta-xml external := "C:\einvoice\files\demo\SETP990000009.fe";
declare variable $mapa external := "..\xq\mapas\campos-factura-det.xml";
declare variable $config external := "demo";
declare variable $uuid external := "";


let $mapa := doc( $mapa )

let $q := motor:compilar( $mapa )

 let $body := doc( $ruta-xml )

 let $doc := if( $body/*/name() = "AttachedDocument" ) then
     parse-xml-fragment( $body/*/*:Attachment[1]/*:ExternalReference/*:Description/string() )
 else
    $body 

 let $r := xquery:eval( $q, map { "": $doc} )

 return ( html:invoice-html( $r, $doc, $config, $uuid ) )
 
  (: return $r :)