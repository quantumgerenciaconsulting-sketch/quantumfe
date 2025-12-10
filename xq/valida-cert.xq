declare variable $config external := "";
declare variable $contenido external := "";

(: Opciones del JSON segun la versión de BaseX :)
declare variable $json-opt := map { 
  "format" : if( starts-with( db:system()/generalinformation/version, "8." ) ) then "map" else "xquery" 
};

let $json := json:parse( $contenido, $json-opt )

let $cert := substring-after( $json("cert-file" ), "," )
return $cert