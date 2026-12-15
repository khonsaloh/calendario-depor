#!/bin/sh
export TZ=UTC

# Uso: ./festivos_modular.sh <archivo_salida.ics> <nombre_calendario> <opciones>
# Ejemplo: ./festivos_modular.sh semana_santa.ics "Semana Santa" -v -p

ARCHIVO_SALIDA="$1"
NOMBRE_CAL="$2"
shift 2

if [ -z "$ARCHIVO_SALIDA" ] || [ -z "$NOMBRE_CAL" ]; then
  echo "Uso: $0 <archivo.ics> <Nombre Calendario> [-v] [-p] [-c] [-a] [-m]"
  exit 1
fi

domingo_pascual() {
  a=$((anus%19))
  b=$((anus%4)); c=$((anus%7))
  k=$((anus/100))
  p=$(((3+8*k)/25))
  q=$((k/4))
  m=$(((15-p+k-q)%30))
  n=$(((4+k-q)%7))
  d=$(((19*a+m)%30))
  e=$(((2*b+4*c+6*d+n)%7))

  [ $((d+e)) -lt 10 ] && fecha="${anus}03$((d+e+22))"
  [ $((d+e)) -ge 10 ] && fecha="${anus}04$((d+e-9))"

  [ $d -eq 28 ] && [ $e -eq 6 ] && [ $a -gt 10 ] && [ "$fecha" = "${anus}0425" ] && fecha="${anus}0418"
  [ "$fecha" = "${anus}0426" ] && fecha="${anus}0419"
  [ ${#fecha} -lt 8 ] && fecha=$(echo "$fecha" | sed 's/./&0/6')
  echo "$fecha"
}

derivado_pascua() {
  domingo_pascual >/dev/null
  fecha=$(date -d "$fecha $dies" +%Y%m%d)
  echo "$fecha"
}

muxia() {
  dom=$(for i in $(seq -w 01 30); do
    date -d "${anus}09${i}" '+%u %Y%m%d' | grep '^7'
  done | cut -d' ' -f2 | sed -n '2p')

  doma=$(for i in $(seq -w 01 30); do
    date -d "${anus}09${i}" '+%u %Y%m%d' | grep '^7'
  done | cut -d' ' -f2 | sed -n '3p')

  [ $(echo "$dom" | tail -c 3) -lt 9 ] && fecha=$doma || fecha=$dom
  echo "$fecha"
}

escribir_bloque() {
  fecha_fin=$(date -d "$fecha + 1 day" +%Y%m%d)
  uid="galicia-${slug}-${anus}@github"
  cat << EOF >> "$ARCHIVO_SALIDA"
BEGIN:VEVENT
DTSTART;VALUE=DATE:${fecha}
DTEND;VALUE=DATE:${fecha_fin}
DTSTAMP:${fecha}T120000Z
UID:${uid}
SUMMARY:${titulo}
DESCRIPTION:${descripcion}
STATUS:CONFIRMED
TRANSP:TRANSPARENT
END:VEVENT
EOF
}

generar_bucle() {
  anus=$(date +%Y)
  limite=$((anus + 10))
  while [ $anus -le $limite ]; do
    $1 >/dev/null
    escribir_bloque
    anus=$((anus + 1))
  done
}

# Inicializar archivo limpio
cat << EOF > "$ARCHIVO_SALIDA"
BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//FestivosGalicia//Modular//ES
CALSCALE:GREGORIAN
METHOD:PUBLISH
X-WR-CALNAME:${NOMBRE_CAL}
EOF

while getopts 'vpacm' opt; do
  case "$opt" in
    v)
      dies="-2 days"; slug="viernes-santo"
      titulo="Viernes Santo"; descripcion="Festivo Semana Santa"
      generar_bucle derivado_pascua
      ;;
    p)
      slug="domingo-pascua"
      titulo="Domingo de Pascua"; descripcion="Domingo de Resurreccion"
      generar_bucle domingo_pascual
      ;;
    c)
      dies="-47 days"; slug="carnaval"
      titulo="Martes de Carnaval"; descripcion="Entroido"
      generar_bucle derivado_pascua
      ;;
    a)
      dies="+39 days"; slug="ascension"
      titulo="Dia de la Ascension"; descripcion="Festivo local"
      generar_bucle derivado_pascua
      ;;
    m)
      slug="muxia"
      titulo="Romaria da Barca (Muxia)"; descripcion="Festa da Barca"
      generar_bucle muxia
      ;;
  esac
done

echo "END:VCALENDAR" >> "$ARCHIVO_SALIDA"
