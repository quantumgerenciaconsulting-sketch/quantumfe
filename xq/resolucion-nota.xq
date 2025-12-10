declare variable $file-path external := "..\..\archivos-chili-system";
declare variable $note-prefix external := "";
(: Numero de la nota pre asignado, si s eenvia, no se hace ningun trabajo para generarlo :)
declare variable $numero-nota external := "";


(: Cuenta el numero de archivos en una carpeta que cumplen un platron de nombre :)
declare function local:contar-archivos( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  return count( $list )
};

(: 
  Obtiene la lista de archivos en una carpeta, con su fecha de ultima modificacion 
:)
declare function local:listar-fecha( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  
  let $temp :=
    for $f in $list 
      return element file {
        attribute name { $f },
        attribute num{ xs:int( fn:analyze-string( $f, "\d+")/*:match[1] ) },
        attribute date { file:last-modified( $ruta || "\" || $f ) }
      }
  
  return element list {
     for $f in $temp order by $f/@date 
        return $f
  }
};

(: 
  Obtiene la lista de archivos en una carpeta, ordenados por numero de factura
:)
declare function local:listar-num( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )
  
  let $temp :=
    for $f in $list 
      return element file {
        attribute name { $f },
        attribute num{ xs:int( fn:analyze-string( $f, "\d+")/*:match[1] ) },
        attribute date { file:last-modified( $ruta || "\" || $f ) }
      }
  
  return element list {
     for $f in $temp order by $f/@num
        return $f
  }
};


(: Genera el informe de archivos a partir de la lista ordenada por nombre :)
declare function local:informe-nombres( $ruta, $patron ){
  let $list := file:list( $ruta, false(), $patron )

  return element entry {
    attribute count { count( $list ) },
    attribute min { min($list) },
    attribute max { max($list) },
    attribute first-file { min($list/@date)   },
    attribute first-date { min($list/@date)   },
    attribute last-date { max($list/@date)   },
    attribute last-file { max($list/@date) }
  }
  
};

(: Genera el informe de archivos a partir de la lista ordenada por fecha :)
declare function local:informe-fechas( $ruta, $patron ){
  let $list := local:listar-fecha( $ruta, $patron )

  return element entry {
    attribute count { count( $list/file ) },
    attribute min { min($list/file/@num) },
    attribute max { xs:int(max($list/file/@num)) },
    attribute last-hour { count( $list/file[ @date > (current-dateTime() - xs:dayTimeDuration("PT1H") ) ] ) },
    attribute last-day { count( $list/file[ @date > dateTime(current-date(),xs:time("00:00:00") ) ] )  },
    element first-file { $list/file[1]   },
    element last-file { $list/file[last()] }
  }
  
};

declare function local:informe-envios( $ruta,$prefijo ){
  let $i := local:informe-fechas( $ruta, $prefijo || "*.nc" )
  
  return $i/@max/string()
};

if ( $numero-nota = '') then
(: No enviaron numero, generar a partir de la ultima nota :)
let $lista-archivos:= file:list($file-path||"\temp\unsigned",false(),$note-prefix||"*.nc")
return if(count($lista-archivos) = 0) then
    $note-prefix || "1"
else (
  let $ultima := local:informe-envios($file-path||"\temp\unsigned\",$note-prefix)
  return $note-prefix ||xs:integer($ultima) + 1
)
else
  replace(  $numero-nota, " ", "" )