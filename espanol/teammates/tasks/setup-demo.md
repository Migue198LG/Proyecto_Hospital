# Instructivo: preparar la laptop para la demo

Este instructivo prepara una laptop con Windows para presentar la app con la base de datos real. Haz cada paso en orden. La guía completa está en [app/README.md](../../app/README.md).

## 1. Instala esto (una sola vez)

1. Git: https://git-scm.com/downloads
2. Node.js, versión LTS: https://nodejs.org/
3. SQL Server 2019 o posterior, edición Developer o Express.
4. SQL Server Management Studio (SSMS).

## 2. Baja el proyecto

1. Abre PowerShell.
2. Escribe: `git clone https://github.com/Migue198LG/Proyecto_Hospital.git`
3. Escribe: `cd Proyecto_Hospital`
4. Si ya tienes el proyecto, escribe: `git switch main` y después `git pull`

## 3. Prepara SQL Server (una sola vez)

1. Abre **SQL Server Configuration Manager**.
2. Activa **TCP/IP** en "SQL Server Network Configuration".
3. Abre TCP/IP > "IP Addresses" > "IPAll". Borra "TCP Dynamic Ports". Escribe `1433` en "TCP Port".
4. En SSMS, abre las propiedades del servidor > "Security". Elige **SQL Server and Windows Authentication mode**.
5. Reinicia el servicio de SQL Server.

## 4. Crea la base de datos

1. En SSMS, abre `espanol/DB/000_reiniciar_base.sql` y ejecútalo (F5). Este paso borra la base `Hospital` si ya existe.
2. Abre `espanol/DB/hospital_completo.sql` y ejecútalo (F5).
3. Revisa la pestaña "Messages". No debe haber errores en rojo.
4. En una consulta nueva, escribe y ejecuta: `ALTER LOGIN app_hospital WITH PASSWORD = N'tu-contraseña';`

No ejecutes los archivos de `espanol/DB/pruebas/` en esta base. Cambian los datos de la demo.

## 5. Configura la app

1. Copia `app/.env.example` como `app/.env`.
2. En `app/.env`, escribe estos valores:
   - `USE_MOCKS=false`
   - `DB_PASSWORD=tu-contraseña` (la del paso 4)
   - Deja los otros valores igual.
3. Nunca subas el archivo `.env` a GitHub.

## 6. Ejecuta la app

1. Escribe: `cd app`
2. Escribe: `npm install`
3. Escribe: `npm run build`
4. Escribe: `npm start`
5. Abre http://localhost:3000/api/health. Debe decir `"db":"up"`.
6. Abre http://localhost:3000 y elige un paciente de prueba.

Para editar código, usa `npm run dev` en lugar de `npm run build` y `npm start`, y abre http://localhost:5173. Los cambios se ven solos, sin reiniciar.

## 7. Si algo falla

| Problema | Solución |
| --- | --- |
| `"db":"down"` | Revisa que el servicio de SQL Server está activo, que TCP/IP usa el puerto 1433 y que la contraseña del `.env` es correcta. |
| La página dice "base de datos: mock" | Cambia `USE_MOCKS` a `false` en `app/.env`. |
| `npm` no funciona en PowerShell | Usa "Símbolo del sistema" (cmd) en lugar de PowerShell. |
| Una cita da error | Crea la base otra vez (paso 4). Usa una fecha de 48 horas a 3 meses en el futuro. |
