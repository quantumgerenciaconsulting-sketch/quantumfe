declare variable $file-path external := "..\\..\\archivos-chili-system";
declare variable $active-prefix external := "";

let $resoluciones := json-doc("..\config\resolucion.json")
(:~ Obtiene el tecnical id apartir del prefijo en el config ~:)
return for $index in (1 to array:size($resoluciones("ResponseList")))
    return if($resoluciones("ResponseList")($index)("Prefix") = $active-prefix) then
        json:serialize($resoluciones("ResponseList")($index))
    else
        ()