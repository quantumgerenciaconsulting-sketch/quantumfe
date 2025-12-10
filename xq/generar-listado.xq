import module namespace motor = 'http://creativosdigitales.co/paradigma' at '..\xq\paradigma.xqm';
import module namespace dix="crd:dian:index" at '..\xq\indice-dian.xqm';
import module namespace html = 'crd:fe:html' at '..\xq\html.xqm';

declare variable $ruta-xml external := "C:\einvoice\files\chili";
declare variable $mapa external := "..\xq\mapas\encabezado.xml";
declare variable $nit-empresa external := "";

 let $dir := $ruta-xml 

let $archivos := ( file:list( $dir, false(), "*.fe" ),  file:list( $dir, false(), "*.nc" ) )

let $documentos := 
  for $f in $archivos  
   let $body := doc( $dir || "\" || $f )
   return dix:indice-doc( $body/*, $nit-empresa )

let $r := $documentos
(: return $documentos :)

 (: Armar resultado :)
  return  
 html:detail-table( $r, $documentos )  
