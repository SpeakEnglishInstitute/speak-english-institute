# Speak English Institute — configuración del portal de alumnos

Este repositorio es público y se utiliza para publicar la web estática. **No se deben guardar aquí nombres, DNI, notas, pagos, reportes, claves ni datos reales de alumnos.**

La base de datos se alojará por separado en Supabase. El archivo `supabase/schema.sql` crea las tablas y las reglas de acceso; no contiene datos personales ni claves.

## Qué va a poder gestionar el instituto

- **Situación arancelaria:** cuotas, matrícula y cuadernillo, importes, vencimientos y estado.
- **Resultados de exámenes:** nota escrita, oral y final, con publicación controlada.
- **Reportes:** asistencia, tareas, progreso y comentarios docentes.
- **Fechas de examen:** fecha, grupo, contenidos y modalidad.

Las familias solo podrán leer registros publicados y vinculados a su cuenta. La cuenta administradora podrá cargar y modificar información.

## Primeros pasos en Supabase

1. Crear una cuenta en [Supabase](https://supabase.com/) y un proyecto nuevo.
2. Elegir una región cercana disponible. Guardar la contraseña de la base de datos en un gestor de contraseñas.
3. Abrir **SQL Editor → New query**, copiar todo el contenido de `supabase/schema.sql` y ejecutar.
4. En **Authentication → Users**, crear la cuenta de administración del instituto con un correo real y una contraseña fuerte.
5. Copiar el UUID de esa cuenta. En el SQL Editor ejecutar, reemplazando el UUID:

```sql
insert into public.user_roles (user_id, role)
values ('UUID-DE-LA-CUENTA-ADMIN', 'admin')
on conflict (user_id)
do update set role = excluded.role;
```

6. Desactivar el registro público de usuarios que no se necesite. Las cuentas de las familias se crearán y vincularán a sus alumnos de forma controlada.

## Acceso de las familias

El DNI por sí solo no es una contraseña: suele ser conocido o aparecer en documentación. Para proteger calificaciones, asistencia e información de pagos, el portal debe pedir el DNI **y una clave privada de acceso** (o una alternativa de autenticación verificada). Una familia podrá estar vinculada a más de un alumno.

La autenticación y el vínculo entre cuenta y alumno se conectarán en la siguiente etapa. No introducir datos reales hasta haber probado que una cuenta familiar no puede consultar los registros de otra familia.

## Actualizar datos visibles de familias

Después de la primera configuración, ejecutar una vez el archivo `supabase/migrations/002_guardian_contact_details.sql` desde **SQL Editor → New query**. Agrega el nombre y correo de contacto de cada familiar a la tabla `guardians`, sin borrar vínculos existentes.

En el panel Administración → **Vincular familias**, volver a guardar el vínculo existente con el mismo alumno y UID, completando nombre, correo y parentesco. La operación actualiza el vínculo existente en vez de duplicarlo.

## Conexión web implementada

La web estática de GitHub Pages usa estos archivos:

- `assets/js/supabase-client.js`: URL del proyecto y Publishable key. Esta clave es pública y está diseñada para aplicaciones de navegador.
- `admin.html`: acceso de administración con correo y contraseña; verifica el rol `admin` antes de mostrar el panel.
- `espacio-familias.html`: acceso familiar con correo y contraseña; muestra solo los estudiantes vinculados a la cuenta y los registros marcados como visibles.

El panel permite cargar alumnos, aranceles, resultados, reportes y fechas de examen, además de vincular cuentas familiares con estudiantes.

### Acceso a las páginas

- Administración: `/admin.html`
- Portal de familias: `/espacio-familias.html`

Las cuentas de las familias se crean en **Authentication → Users** de Supabase. Luego, desde el panel de administración, se vinculan al alumno usando el UID de Auth. No uses el DNI como única credencial de acceso.

## Conectar el sitio

Cuando el proyecto de Supabase esté creado, para configurar el sitio solo se necesitarán:

- **Project URL**
- **Publishable key** (o la clave pública heredada `anon`, si ese proyecto aún la muestra)

Estas dos credenciales públicas pueden usarse en el navegador únicamente porque todas las tablas tienen RLS. **Nunca** copiar al HTML, JavaScript, GitHub o chat la clave `service_role`, una secret key o la contraseña de la base de datos.

## Límites del plan gratuito

Supabase ofrece un plan Free de USD 0 con límites de uso; entre ellos, 500 MB de base de datos por proyecto y pausa de proyectos con una semana de inactividad. El plan Free no incluye copias automáticas de seguridad. Para datos académicos y administrativos reales, será importante preparar una rutina de exportación/copia de respaldo y revisar los límites antes de depender del portal durante todo el ciclo lectivo.

- [Planes y límites de Supabase](https://supabase.com/pricing)
- [Autenticación de Supabase](https://supabase.com/docs/guides/auth)
- [Row Level Security y políticas de acceso](https://supabase.com/docs/guides/database/postgres/row-level-security)

## Prueba obligatoria antes de usar datos reales

1. Crear dos alumnos ficticios y dos cuentas familiares ficticias.
2. Vincular cada cuenta únicamente con su propio alumno en `public.guardians`.
3. Publicar un pago, una nota y un reporte de prueba por alumno.
4. Iniciar sesión con cada familia y confirmar que no puede leer información del otro alumno.
5. Confirmar que solo el administrador puede insertar, modificar o borrar registros.
6. Borrar los datos de prueba antes de cargar datos reales.
