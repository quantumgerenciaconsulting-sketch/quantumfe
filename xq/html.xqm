module namespace html="crd:fe:html";

import module namespace ev="crd:dian:eventos" at '..\xq\eventos.xqm';
import module namespace dix="crd:dian:index" at '..\xq\indice-dian.xqm';

declare function html:headers(){
    <thead>
    <tr>
      <th>tipo</th>
      <th>sentido</th>

      <th>numero</th>
      <th>fecha</th>
      <th>año</th>
      <th>mes</th>

      <th>tipo-ref</th>
      <th>numero-ref</th>
      <th>fecha-ref</th>

      <th>documento_emisor</th>
      <th>nombre_emisor</th>
      <th>email_emisor</th>
      <th>documento_receptor</th>
      <th>nombre_receptor</th>
      <th>email_receptor</th>
      <th>subtotal</th>
      <th>total_sin_impuestos</th>
      <th>gran_total</th>
      <th>Referencias</th>
      <th>Eventos</th>
      <th>CUFE/CUDE</th>
      <th>ruta</th>
    </tr>
  </thead>
};

declare function html:mini-headers(){
    <thead>
    <tr>
      <th>numero</th>
      <th>fecha</th>

      <th>documento_receptor</th>
      <th>nombre_receptor</th>
      
      <th>acuse</th>
      <th>recibo</th>
      <th>expresa</th>
      <th>tacita</th>
      <th>rechazo</th>
      <th>uuid</th>
      
    </tr>
  </thead>
};


declare function html:mini-row( $d, $db ){
  <tr>
      
     { (: <td><a href="https://catalogo-vpfe.dian.gov.co/document/searchqr?documentkey={$d/uuid/string()}" target="_blank">{$d/numero/string()}</a></td> :) }
      <td>{$d/numero/string()}</td>
      <td>{$d/fecha/string()}</td>

      <td>{$d/documento_receptor/string()}</td>
      <td>{$d/nombre_receptor/string()}</td>

      <td>{ ev:fecha-evento( $d, '030' ) }</td>
      <td>{ ev:fecha-evento( $d, '032' ) }</td>
      <td>{ ev:fecha-evento( $d, '033' ) }</td>
      <td>{ ev:fecha-evento( $d, '034' ) }</td>
      <td>{ ev:fecha-evento( $d, '031' ) }</td>
      <td>{$d/uuid/string()}</td>
    </tr>      
};


declare function html:list-headers(){
    <thead>
    <tr>
      <th>numero</th>
      <th>fecha</th>

      <th>documento_receptor</th>
      <th>nombre_receptor</th>
      
      <th>email</th>

      <th>valor</th>
      <th>estado</th>

      <th>uuid</th>
      
    </tr>
  </thead>
};


declare function html:list-row( $d, $db ){
  <tr>
      
     { (: <td><a href="https://catalogo-vpfe.dian.gov.co/document/searchqr?documentkey={$d/uuid/string()}" target="_blank">{$d/numero/string()}</a></td> :) }
      <td>{$d/numero/string()}</td>
      <td>{$d/fecha/string()}</td>

      <td>{$d/documento_receptor/string()}</td>
      <td>{$d/nombre_receptor/string()}</td>
      <td>{$d/email_receptor/string()}</td>

      <td>{$d/gran_total/string()}</td>
      <td>{$d/estado/string()}</td>
      
      <td>{$d/uuid/string()}</td>
    </tr>      
};

declare function html:row( $d, $db ){
  <tr>
      <td>{$d/tipo/string()}</td>
      <td>{$d/sentido/string()}</td>

      <td>{$d/numero/string()}</td>
      <td>{$d/fecha/string()}</td>
      <td>{$d/año/string()}</td>
      <td>{$d/mes/string()}</td>

      <td>{$d/tipo-ref/string()}</td>
      <td>{$d/numero-ref/string()}</td>
      <td>{$d/fecha-ref/string()}</td>
      <td>{$d/documento_emisor/string()}</td>
      <td>{$d/nombre_emisor/string()}</td>
      <td>{$d/email_emisor/string()}</td>
      <td>{$d/documento_receptor/string()}</td>
      <td>{$d/nombre_receptor/string()}</td>
      <td>{$d/email_receptor/string()}</td>
      <td>{$d/subtotal/string()}</td>
      <td>{$d/total_sin_impuestos/string()}</td>
      <td>{$d/gran_total/string()}</td>
      <td>{ (: dix:numero-notas( $d ) :) }</td>
      <td>{ ev:lista-eventos( $d ) }</td>
      <td>{$d/uuid/string()}</td>
      <td>{$d/ruta/string()}</td>
    </tr>      
};


declare function html:detail-table( $d, $db ){
  element table {
    attribute id {"listado"},
    html:list-headers()
    (: element thead {
      element tr {
        for $h in head($d)/*/* 
          return element td { $h/name() }
      }
    } :),
    element tbody {
    for $row in $d
      return html:list-row($row,$db)
      (: element tr {
            for $c in $row/* 
              return element td { $c/string() }
      } :)
    }
  }
};

declare function html:html( $doc, $db ){
    let $names := distinct-values( $doc/name() )
    let $result :=
    for $n in $names
      let $g := $doc[ name() = $n ]
      return element div {
        (: element h2 {  head($g)/name() }, :)
        (: Determinar si es un elemento multiple de detalle o unico :)
        if ( count($g) > 1 ) then
          html:detail-table( $g, $db )
        else
          element table {
            for $r in $g/*
              return element tr {
                element td { $r/name() },
                element td { $r/string() }
              }
          }
      }
    return $result
};



declare function html:invoice-detail( $d ){
  element table {
    element thead {
      element tr {
        for $h in head($d)/* 
          return element td { $h/name() }
      }
    },
    element tbody {
    for $row in $d
      return element tr {
            for $c in $d/* 
              return element td { $c/string() }
      }
    }
  }
};


declare function html:invoice-html( $doc, $source, $config, $uuid ){
    let $names := distinct-values( $doc/name() )
    let $result :=
    for $n in $names
      let $g := $doc[ name() = $n ]
      return element div {
        element h2 {  head($g)/name() },
        (: Determinar si es un elemento multiple de detalle o unico :)
        if ( count($g) > 1 ) then
          html:invoice-detail( $g )
        else
          element table {
            for $r in $g/*
              return element tr {
                element td { $r/name() },
                element td { $r/string() }
              }
          }
      }
    return element html { 
      element head {
             <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" integrity="sha384-QWTKZyjpPEjISv5WaRU9OFeRpok6YctnYmDr5pNlyT2bRjXh0JMhjY6hW+ALEwIH" crossorigin="anonymous" />    
 
      },
      element body {
      html:buttons($config, $uuid, $source),
      $result
      }}
};


declare function html:buttons($config,$uuid,$doc){
  <nav class="navbar navbar-expand-lg navbar-light bg-light">
    <div class="d-flex w-100 navbar-expand-lg">
      <ul class="navbar-nav me-auto mb-2 mb-lg-0 d-flex flex-row">
        <li class="nav-item nav-link"> 
          <a href="/api/user-status/{$config}/{$uuid}" target="__blank" class="nav-link" >Status</a> 
        </li>
        <li class="nav-item nav-link"> 
          <a href="/api/pdf/{$config}/{$uuid}" target="__blank" class="nav-link" >PDF</a> 
        </li>
        <li class="nav-item nav-link"> 
          <a href="/api/xml/{$config}/{$uuid}" target="__blank" class="nav-link" >XML</a> 
        </li>
        <li class="nav-item nav-link"> 
          <a href="/api/json/{$config}/{$uuid}" target="__blank" class="nav-link" >JSON</a> 
        </li>
        <li class="nav-item nav-link"> 
          <a href="/api/email/{$config}/{$uuid}" target="__blank" class="nav-link" >e-mail ✉</a> 
        </li>
        <li class="nav-item nav-link"> 
          <a href="https://catalogo-vpfe.dian.gov.co/document/searchqr?documentkey={ $doc/*/*:UUID }"
             target="__blank" class="nav-link" >DIAN</a> 
        </li>
    </ul>  
    
      <form class="d-flex navbar-form navbar-left" role="Search" action="/api/email/{$config}/{$uuid}" method="GET" >
        <div class="form-group d-flex align-items-center" style="display:inline-block" >         
          <input type="text" class="form-control me-8" placeholder="Enviar por correo" name="address" />
        <button type="submit" class="btn btn-default"><span class="glyphicon glyphicon-search"></span></button>
        </div>
      </form>
          
    </div>
  </nav>
};
