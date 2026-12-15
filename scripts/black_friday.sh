#!/bin/sh
export TZ=UTC

SALIDA="${1:-calendarios/black_friday.ics}"
NOMBRE_CAL="${2:-Black Friday}"
ANIO_INICIO="${3:-$(date +%Y)}"
ANIOS_EXTRA="${4:-1}"

mkdir -p "$(dirname "$SALIDA")"

cat << EOF > "$SALIDA"
BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//Alertas Personales//Black Friday//ES
X-WR-CALNAME:$NOMBRE_CAL
CALSCALE:GREGORIAN
METHOD:PUBLISH
EOF

anio=$ANIO_INICIO
limite=$((ANIO_INICIO + ANIOS_EXTRA))

while [ "$anio" -le "$limite" ]; do
  # El cuarto jueves de noviembre cae entre el 22 y el 28 de noviembre
  # El viernes siguiente (Black Friday) cae entre el 23 y el 29 de noviembre
  bf=""
  for d in 23 24 25 26 27 28 29; do
    dow=$(date -d "${anio}-11-${d}" +%u)
    if [ "$dow" -eq 5 ]; then
      bf="${anio}-11-${d}"
      break
    fi
  done

  # Semana de Black Friday: desde el lunes previo (-4 dias) hasta el martes siguiente a Cyber Monday (+4 dias exclusivo)
  inicio=$(date -d "$bf - 4 days" +%Y%m%d)
  fin=$(date -d "$bf + 4 days" +%Y%m%d)
  bf_texto=$(date -d "$bf" +%d/%m/%Y)
  uid="blackfriday-${anio}@alertas-personales"

  cat << EOF >> "$SALIDA"
BEGIN:VEVENT
DTSTART;VALUE=DATE:$inicio
DTEND;VALUE=DATE:$fin
DTSTAMP:${anio}0101T000000Z
UID:$uid
SUMMARY:Semana Black Friday (Renovar TradingView)
DESCRIPTION:Renovar suscripcion TradingView. Dia central de Black Friday: $bf_texto
STATUS:CONFIRMED
TRANSP:TRANSPARENT
BEGIN:VALARM
TRIGGER:PT9H
ACTION:DISPLAY
DESCRIPTION:Renovar suscripcion TradingView - Semana Black Friday
END:VALARM
END:VEVENT
EOF

  anio=$((anio + 1))
done

echo "END:VCALENDAR" >> "$SALIDA"
