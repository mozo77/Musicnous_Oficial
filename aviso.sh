#!/data/data/com.termux/files/usr/bin/bash
# Publica un "Aviso del desarrollador" para los usuarios de MusicNous (1.92.0 o más nueva).
# Se usa DESDE EL REPO WEB (~/Musicnous_Oficial), nunca desde el del código.
#
#   bash aviso.sh "Texto en español" "Text in English" [version_code_minimo]
#
# Ejemplo:
#   bash aviso.sh "Corregí el error 502 al buscar letras." "Fixed the 502 error when fetching lyrics."
#
# Agrega el aviso a avisos.json (junto a release.json), hace commit y push. La app lo recibe en su próxima revisión
# (al abrirla, o cada 6 h con la app abierta). version_code_minimo (opcional): solo lo ven las apps con ese versionCode o más.

REPO="${MUSICNOUS_WEB:-$HOME/Musicnous_Oficial}"
ES="$1"
EN="$2"
MIN="${3:-0}"

if [ -z "$ES" ]; then
  echo "Uso: bash aviso.sh \"Texto en español\" \"English text\" [version_code_minimo]"
elif [ ! -d "$REPO/.git" ]; then
  echo "No encuentro el repo web en $REPO (define MUSICNOUS_WEB si está en otro lado)."
elif ! git -C "$REPO" remote -v | grep -q "Musicnous_Oficial"; then
  echo "Ese repo no es Musicnous_Oficial. No se publica nada."
else
  REL=$(find "$REPO" -maxdepth 2 -name release.json -not -path "*/.git/*" | head -n 1)
  if [ -z "$REL" ]; then
    echo "No encuentro release.json dentro de $REPO."
  else
    ARCH="$(dirname "$REL")/avisos.json"
    git -C "$REPO" pull --rebase -q
    python3 - "$ARCH" "$ES" "$EN" "$MIN" <<'PY'
import json, os, sys, datetime
ruta, es, en, minimo = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4] or 0)
datos = {"avisos": []}
if os.path.exists(ruta):
    with open(ruta, encoding="utf-8") as f:
        datos = json.load(f)
lista = datos.setdefault("avisos", [])
nuevo = {"id": max([a.get("id", 0) for a in lista] + [0]) + 1,
         "fecha": datetime.date.today().isoformat(), "es": es[:600]}
if en:
    nuevo["en"] = en[:600]
if minimo:
    nuevo["min_code"] = minimo
lista.append(nuevo)
datos["avisos"] = sorted(lista, key=lambda a: a["id"], reverse=True)[:30]
with open(ruta, "w", encoding="utf-8") as f:
    json.dump(datos, f, ensure_ascii=False, indent=2)
    f.write("\n")
print("Aviso", nuevo["id"], "agregado.")
PY
    if [ $? -eq 0 ]; then
      git -C "$REPO" add -A && git -C "$REPO" commit -q -m "Aviso del desarrollador: ${ES:0:60}" && git -C "$REPO" push && echo "Publicado: los usuarios lo recibirán en su próxima revisión."
    else
      echo "No se pudo escribir el aviso (¿está instalado python3? pkg install python)."
    fi
  fi
fi
