# Kokorosd Entreno

App web (PWA) de entreno para los alumnos de la Asociación Kokorosd de Silat y otras AAMM.
Herramienta interna, gratuita y sin fines de lucro.

- `index.html`, `app.css`, `app.js`: la app. El código es público y no contiene datos de nadie.
- `supabase/`: esquema SQL y datos iniciales. Las cuentas y los registros viven en Supabase, protegidos por permisos por fila.
- Acceso: alias y contraseña creados por el maestro. Internamente el alias se convierte en `alias@kokorosd.example`.

Ejercicios e imágenes: [Free Exercise DB](https://github.com/yuhonas/free-exercise-db) (dominio público, Unlicense).

## Actualizar las cuotas pendientes (maestro dice «actualiza las cuotas»)
1. Descargar de Drive `Listado de socios.xlsx` (id `1FOfKOGuRFr20TeWxiTIRT8Wjai3upB6j`, propietario clubkokorodp@gmail.com; solo se lee la pestaña «Cuotas para la app», alias = columna B).
2. Leer la clave de `clave-cuotas-kokorosd.txt` (Drive del maestro, id `1zzQ1EGM4Zfq9tleemYkCCa8jcfx3ev28`) y guardarla en un archivo fuera del repositorio.
3. `python3 -I tools/cuotas_cifrar.py LISTADO.xlsx FICHERO_CLAVE` → regenera `content/cuotas.enc.json` (cifrado AES-GCM; nunca se sube la clave).
4. Subir versión (app.js VERSION y sw.js), commit y push. El maestro pulsa «Sincronizar cuotas» en la pestaña Alumnos.
Reglas: solo 2026 en adelante; se ignoran alias sin fecha de ingreso, bajas y cuota vacía o 0.
