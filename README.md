# Chatbot El Berenjenal — Backend (Flask + DeepSeek)

Backend del chatbot del huerto comunitario **El Berenjenal** (asociación Vagamundis, La Luisiana, Sevilla).

Las respuestas las da **HortensIA**, una vecina de 68 años de la campiña sevillana, salada y chicharachera, usando el modelo `deepseek-chat` de DeepSeek con la documentación del proyecto (`repositories/*.md`) como contexto.

## Cómo funciona

1. **Temas vetados** (`repositories/forbidden_topics.json`): si la pregunta coincide con una palabra clave vetada se responde con la respuesta fija, **sin llamar a la API**.
2. **Fast-path de FAQs** (`repositories/faqs.json`): si la pregunta coincide exactamente con una FAQ (normalizando mayúsculas, acentos y espacios) se devuelve su respuesta literal, también sin gastar API.
3. **HortensIA (DeepSeek)**: se envía un `system` con la personalidad + reglas + el contenido concatenado de los `.md`, el historial de la conversación y la pregunta.
4. **Fallback**: si la API falla, se devuelve una respuesta de cortesía en personaje. **El widget nunca recibe un HTTP 500.**

El system prompt se construye una sola vez y es estable, así que DeepSeek cachea automáticamente ese prefijo (`prompt_cache_hit_tokens` aparece en el log como `cached_tokens`), lo que abarata mucho las peticiones.

## Contrato del endpoint

```http
POST /chat
Content-Type: application/json

{"pregunta": "¿Cómo se hace el compost?", "session_id": "uuid-opcional"}
```

Respuesta (HTTP 200 en cualquier respuesta del chat):

```json
{"respuesta": "…", "fuente": ""}
```

- `fuente` es `"faqs.json"` cuando responde el atajo de FAQs y `""` cuando responde HortensIA (el widget sólo pinta la etiqueta `📄 fuente` si viene informada).
- `session_id` es opcional: sin él no hay memoria de conversación.

Comprobación de estado:

```bash
curl http://localhost:5000/
```

## Estructura

```
backend/app.py                        # Aplicación Flask (HortensIA + DeepSeek)
repositories/                         # Base de conocimiento y datos
  ├── info-berenjenal.md              # Proyecto, asociación, contacto, ubicación…
  ├── manual.md                       # Permacultura (referencia general)
  ├── suelo.md, riego.md,
  │   compost.md, plantas.md          # Fichas técnicas
  ├── faqs.json                       # Atajo de preguntas frecuentes
  └── forbidden_topics.json           # Temas vetados (vacío por defecto)
chatbot-berenjenal-widget/            # Plugin de WordPress (v1.1.0)
chatbot-berenjenal-widget.zip         # Plugin empaquetado, listo para subir
requirements.txt                      # Flask, flask-cors, gunicorn
.env.example                          # Plantilla de variables de entorno
```

Todo lo que se escriba en los `.md` (horarios, correos, fechas, precios) pasa a formar parte del contexto de HortensIA: **no hay que tocar código para actualizar la información**.

## Instalación

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
```

## Configuración (clave de DeepSeek)

1. Crea una cuenta en <https://platform.deepseek.com> y entra en **API keys**.
2. Genera una clave y cópiala (sólo se muestra una vez).
3. Configúrala:

   - **En local**: `cp .env.example .env` y pega la clave en `DEEPSEEK_API_KEY=…`. El archivo `.env` está en `.gitignore`, no se sube nunca.
   - **En Render**: *Dashboard → tu servicio → Environment → Add Environment Variable* → `DEEPSEEK_API_KEY` = la clave. Los redeploys la conservan.

Variables soportadas:

| Variable           | Obligatoria | Por defecto                                        |
| ------------------ | :---------: | -------------------------------------------------- |
| `DEEPSEEK_API_KEY` |     sí      | —                                                   |
| `DEEPSEEK_API_URL` |     no      | `https://api.deepseek.com/chat/completions`         |
| `DEEPSEEK_MODEL`   |     no      | `deepseek-chat`                                     |
| `CONTACTO_EMAIL`   |     no      | `info@vagamundis.org`                               |
| `ALLOWED_ORIGINS`  |     no      | `*` (cualquier origen)                              |
| `PORT`             |     no      | `5000` (Render lo inyecta solo)                     |

Sin `DEEPSEEK_API_KEY` el backend arranca igualmente y responde con el mensaje de fallback en personaje (verás `"error": "DEEPSEEK_API_KEY no configurada"` en los logs).

## Ejecución local

```bash
python backend/app.py
```

Escucha en `0.0.0.0:5000`. Prueba rápida:

```bash
curl -X POST http://localhost:5000/chat \
  -H "Content-Type: application/json" \
  -d '{"pregunta": "¿Cómo se hace el compost?", "session_id": "prueba-1"}'
```

```json
{"respuesta": "¡Ay, mi arma! Pues mira…", "fuente": ""}
```

## Personalidad (HortensIA)

El prompt vive en `backend/app.py` (`PERSONALIDAD` + `build_system_prompt()`):

- 68 años, campiña sevillana, salada, chicharachera y campechana, con expresiones andaluzas naturales (`mi arma`, `quillo`, `ojú`…) sin pasarse con la fonética.
- Respuestas breves (2–5 frases) salvo que se pida detalle.
- **Datos concretos** (fechas, horarios, precios, contactos, ubicación): sólo del contexto. Si no están, lo dice con gracia y deriva al correo del proyecto. **Nunca inventa.**
- Nada de política, religión ni temas sensibles; se esquivan con simpatía.
- Si le preguntan si es una IA, no lo niega: es «la HortensIA, la vecina digital de El Berenjenal».

Para cambiar el tono o las reglas, edita `build_system_prompt()`; para cambiar los **datos**, edita los `.md`.

## Temas vetados

`repositories/forbidden_topics.json` es una lista de temas con sus palabras clave y la respuesta exacta que se devuelve (se comprueba **antes** de llamar al modelo):

```json
[
  {
    "keywords": ["partido político", "elecciones"],
    "respuesta": "¡Anda ya, quillo! De esas cosas no hablo yo, que me caliento. 🌱"
  }
]
```

Vacío (`[]`) = sin temas vetados.

## Memoria de conversación

El widget envía un `session_id` (UUID nuevo en cada carga de página: recargar = conversación nueva). El backend guarda en memoria los **últimos 6 mensajes** por sesión:

- caducidad de **30 minutos** sin actividad,
- máximo de **500 sesiones** (se descarta la más antigua, LRU),
- **se pierde al reiniciar** el proceso (aceptable en el plan gratuito de Render).

## Logs

Una línea JSON por petición en stdout (visible en *Render → Logs*):

```json
{"timestamp": "2026-01-15T10:30:04+00:00", "session_id": "6f1c…", "question": "¿Cómo se hace el compost?", "answer": "¡Ay, mi arma!…", "fuente": "", "tokens_in": 3120, "tokens_out": 128, "cached_tokens": 3008, "latency_ms": 1840, "fallback": false}
```

Si algo falla, la línea incluye además `"fallback": true` y `"error": "…"`.

## Tiempos y robustez

- `max_tokens: 350`, `temperature: 0.8`, `model: deepseek-chat`.
- Timeout de **8 s por intento** y **1 reintento** con backoff de **2 s** → tope de **18 s**, por debajo de los 25 s que espera el widget.
- Sólo se reintenta lo que tiene sentido (429, 5xx, timeouts, red); un 401/400 falla al momento.
- Preguntas de más de 1000 caracteres se recortan antes de enviarlas.

## Despliegue en Render

Servicio **Web Service** (plan free) conectado al repo, redeploy automático al hacer push a `main`:

- **Build command**: `pip install -r requirements.txt`
- **Start command**: `gunicorn backend.app:app --workers 1 --threads 8 --worker-class gthread --timeout 60`
- **Environment**: `DEEPSEEK_API_KEY` (y opcionalmente `CONTACTO_EMAIL`, `ALLOWED_ORIGINS`).

> Por qué `--workers 1 --threads 8`: las peticiones a DeepSeek tardan segundos, así
dos hilos evitan que una pregunta bloquee a la siguiente, pero **no subas el
número de workers**: la memoria de conversación vive en el proceso, y con varios
workers cada uno tendría su propio historial.
>
> Si el servicio está dormido (plan free se suspende tras ~15 min sin tráfico), la
> primera petición puede tardar 30-60 s y el widget se rendirá a los 25 s. Si eso
> molesta, programa un ping cada 10 minutos (por ejemplo con cron-job.org) a la
> URL raíz `/`.

## Widget de WordPress

El plugin `chatbot-berenjenal-widget` (v1.1.0) es el frontend: botón flotante y shortcode `[chatbot_berenjenal]`. Tras cambiar el JS o el PHP hay que **volver a empaquetar** `chatbot-berenjenal-widget.zip` y reinstalarlo en WordPress (Plugins → Añadir nuevo → Subir plugin).

En **Ajustes → Chatbot El Berenjenal** se configura la URL del endpoint, por ejemplo `https://tu-backend.onrender.com/chat`.

## Problemas habituales

| Síntoma | Causa probable |
| --- | --- |
| Siempre responde el mensaje de disculpa | Falta `DEEPSEEK_API_KEY` o la clave no es válida (mira `error` en los logs). |
| `latency_ms` cerca de 18000 y `fallback: true` | DeepSeek no responde a tiempo; el widget ya recibe una respuesta de cortesía. |
| El widget dice que no puede conectar | URL del endpoint mal configurada en los ajustes del plugin, o backend dormido (el plan free de Render tarda 30-60 s en despertar la primera vez). |
| `cached_tokens: 0` siempre | Normal en la primera petición tras un reinicio; luego el prefijo se cachea. |
