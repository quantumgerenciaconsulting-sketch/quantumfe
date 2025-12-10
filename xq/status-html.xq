import module namespace html="crd:fe:html" at '..\xq\html.xqm';

declare variable $status external := '';
declare variable $config external := '';
declare variable $uuid external := '';

(: Opciones del JSON segun la versión de BaseX :)
declare variable $json-opt := map { 
  "format" : if( starts-with( db:system()/generalinformation/version, "8." ) ) then "map" else "xquery" 
};


let $s := json:parse( $status )/json
let $r :=
<html>
  <head>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" integrity="sha384-QWTKZyjpPEjISv5WaRU9OFeRpok6YctnYmDr5pNlyT2bRjXh0JMhjY6hW+ALEwIH" crossorigin="anonymous" />    
  </head>
  <body>

  {
    html:buttons( $config, $uuid, () )
  }

  <h1>{ $s/number/string() } : { $s/message/string() }</h1>
  {
    for $e in $s/fail return 
      <p>FATAL: {$e/string()}</p>
  }
  {
    for $e in $s/errors/_ return 
      <p>ERROR: {$e/status/string()} : {$e/detail/string()}</p>
  }
  {
    for $e in $s/warnings/_ return 
      <p>ADVERTENCIA: {$e/status/string()} : {$e/detail/string()}</p>
  }
  </body>
</html>

return $r