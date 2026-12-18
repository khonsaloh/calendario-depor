#!/bin/dash
export TZ=UTC

# Uso: ./festivos_modular.sh <archivo_salida.ics> <nombre_calendario> <opciones>
# Ejemplo: ./festivos_modular.sh dinamicos.ics "Festivos Dinamicos" -c -n

ARCHIVO_SALIDA="$1"
NOMBRE_CAL="$2"
shift 2

if [ -z "$ARCHIVO_SALIDA" ] || [ -z "$NOMBRE_CAL" ]; then
  echo "Uso: $0 <archivo.ics> <Nombre Calendario> [-v] [-p] [-c] [-a] [-n]"
  exit 1
fi

# --- Una única lectura del reloj del sistema ---
STAMP_ACTUAL=$(date -u +%Y%m%dT%H%M%SZ)
HOY=${STAMP_ACTUAL%T*}
ANIO_ACTUAL=${HOY%????}

# --- Funciones auxiliares de calendario (100% compatible con dash) ---

fecha_a_dias() {
  y=${1%????}
  md=${1#????}
  m=${md%??}
  d=${md#??}

  while [ "${y#0}" != "$y" ] && [ -n "${y#0}" ]; do y=${y#0}; done
  m=${m#0}
  d=${d#0}

  [ $m -le 2 ] && { y=$((y - 1)); m=$((m + 12)); }
  echo $(( 365*y + y/4 - y/100 + y/400 + (153*m - 457)/5 + d - 306 ))
}

dias_a_fecha() {
  z=$(($1 + 306))
  h=$((100*z - 25))
  a=$((h / 3652425))
  b=$((a - a/4))
  y=$(((100*b + h) / 36525))
  c=$((b + z - 365*y - y/4))
  m=$(((5*c + 456) / 153))
  d=$((c - (153*m - 457)/5))
  [ $m -gt 12 ] && { y=$((y + 1)); m=$((m - 12)); }
  printf "%04d%02d%02d\n" "$y" "$m" "$d"
}

dia_semana() {
  dias=$(fecha_a_dias "$1")
  # 1=Lunes ... 5=Viernes ... 7=Domingo
  dow=$(( (dias + 0) % 7 ))
  [ $dow -eq 0 ] && dow=7
  echo "$dow"
}

# --- Lógica de festivos ---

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

  if [ $((d+e)) -lt 10 ]; then
    mes=3; dia=$((d+e+22))
  else
    mes=4; dia=$((d+e-9))
  fi

  [ $d -eq 28 ] && [ $e -eq 6 ] && [ $a -gt 10 ] && [ $mes -eq 4 ] && [ $dia -eq 25 ] && dia=18
  [ $mes -eq 4 ] && [ $dia -eq 26 ] && dia=19

  printf "%04d%02d%02d\n" "$anus" "$mes" "$dia"
}

derivado_pascua() {
  pascua=$(domingo_pascual)
  dias_base=$(fecha_a_dias "$pascua")
  dias_a_fecha $((dias_base + dies))
}

# San Cristovo (Negreira): Viernes más cercano al 10 de julio (entre el 7 y el 13)
san_cristovo_negreira() {
  i=7
  while [ $i -le 13 ]; do
    f_actual=$(printf "%04d07%02d" "$anus" "$i")
    if [ "$(dia_semana "$f_actual")" -eq 5 ]; then
      echo "$f_actual"
      return
    fi
    i=$((i + 1))
  done
}

escribir_bloque() {
  dias_evento=$(fecha_a_dias "$fecha")
  fecha_fin=$(dias_a_fecha $((dias_evento + duracion)))
  uid="galicia-${slug}-${anus}@github"
  cat << EOF >> "$ARCHIVO_SALIDA"
BEGIN:VEVENT
DTSTART;VALUE=DATE:${fecha}
DTEND;VALUE=DATE:${fecha_fin}
DTSTAMP:${STAMP_ACTUAL}
UID:${uid}
SUMMARY:${titulo}
DESCRIPTION:${descripcion}
STATUS:CONFIRMED
TRANSP:TRANSPARENT
END:VEVENT
EOF
}

generar_proximo() {
  anus=$ANIO_ACTUAL
  fecha=$($1)

  if [ "$fecha" -lt "$HOY" ]; then
    anus=$((anus + 1))
    fecha=$($1)
  fi

  escribir_bloque
}

# --- Generación del archivo ---

cat << EOF > "$ARCHIVO_SALIDA"
BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//FestivosGalicia//Modular//ES
CALSCALE:GREGORIAN
METHOD:PUBLISH
X-WR-CALNAME:${NOMBRE_CAL}
EOF

while getopts 'vpcan' opt; do
  duracion=1
  case "$opt" in
    v)
      dies=-2; slug="viernes-santo"
      titulo="Viernes Santo"; descripcion="Festivo Semana Santa"
      generar_proximo derivado_pascua
      ;;
    p)
      slug="domingo-pascua"
      titulo="Domingo de Pascua"; descripcion="Domingo de Resurreccion"
      generar_proximo domingo_pascual
      ;;
    c)
      dies=-50; duracion=4; slug="carnaval"
      titulo="Entroido (Carnaval)"; descripcion="Dias grandes de Entroido (sabado a martes)"
      generar_proximo derivado_pascua
      ;;
    a)
      dies=39; slug="ascension"
      titulo="Dia de la Ascension"; descripcion="Festivo local"
      generar_proximo derivado_pascua
      ;;
    n)
      duracion=3; slug="negreira-san-cristovo"
      titulo="Festas de San Cristovo (Negreira)"; descripcion="Fin de semana de fiestas patronales en Negreira"
      generar_proximo san_cristovo_negreira
      ;;
  esac
done

echo "END:VCALENDAR" >> "$ARCHIVO_SALIDA"
