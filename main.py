import asyncio
import subprocess
import threading
import time
from fastapi import WebSocket, WebSocketDisconnect
from nicegui import app, ui


# --- 1. CÁMARA ---

frame_actual = None
lock = threading.Lock()

def capturar_frames():
    global frame_actual
    comando = [
        'rpicam-vid', '-t', '0', '--codec', 'mjpeg',
        '--width', '640', '--height', '480', '--framerate', '15',
        '--inline', '-o', '-'
    ]
    while True:
        proceso = subprocess.Popen(comando, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        buffer = b''
        try:
            while True:
                datos = proceso.stdout.read(4096)
                if not datos:
                    break
                buffer += datos
                inicio = buffer.find(b'\xff\xd8')
                fin    = buffer.find(b'\xff\xd9')
                if inicio != -1 and fin != -1 and fin > inicio:
                    with lock:
                        frame_actual = buffer[inicio:fin + 2]
                    buffer = buffer[fin + 2:]
        finally:
            proceso.terminate()
        time.sleep(2)

threading.Thread(target=capturar_frames, daemon=True).start()


# --- 2. WEBSOCKET DE VIDEO ---

@app.websocket('/ws/video')
async def websocket_video(websocket: WebSocket):
    await websocket.accept()
    print(f"Cliente conectado: {websocket.client}")
    ultimo = None
    try:
        while True:
            with lock:
                frame = frame_actual
            if frame is not None and frame is not ultimo:
                await websocket.send_bytes(frame)
                ultimo = frame
            await asyncio.sleep(1 / 15)
    except (WebSocketDisconnect, Exception):
        print(f"Cliente desconectado: {websocket.client}")


# --- 3. INTERFAZ ---

@ui.page('/')
async def index():
    ui.page_title('Laboratorio Remoto')
    ui.label('RLAB: Laboratorio mecánica vibratoria').classes('text-2xl font-bold')
    ui.html('<img id="visor" width="640" height="480" style="border-radius:8px; border:2px solid #ccc; background:#000;">')

    ui.separator().classes('w-full my-4')
    ui.button('Encender Motor', on_click=lambda: ui.notify('Comando enviado', type='info')).classes('w-full')
    slider = ui.slider(min=0, max=1023, step=1)
    ui.label().bind_text_from(slider, 'value')

    # run_javascript se ejecuta DESPUÉS de que el DOM está listo
    await ui.run_javascript('''
        const img = document.getElementById("visor");
        const proto = location.protocol === "https:" ? "wss://" : "ws://";
        let delay = 1000;
        function conectar() {
            const ws = new WebSocket(proto + location.host + "/ws/video");
            ws.binaryType = "arraybuffer";
            ws.onmessage = function(e) {
                const vieja = img.src;
                img.src = URL.createObjectURL(new Blob([e.data], {type: "image/jpeg"}));
                if (vieja.startsWith("blob:")) URL.revokeObjectURL(vieja);
            };
            ws.onclose = function() { setTimeout(conectar, delay); delay = Math.min(delay * 1.5, 10000); };
            ws.onopen  = function() { delay = 1000; };
        }
        conectar();
    ''')


ui.run(host='0.0.0.0', port=8000, reload=False)