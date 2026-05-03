# Centro Médico UNI — App de escritorio

Versión de escritorio (Java 21 + Swing) del sistema del centro médico. Comparte
dominio, branding y **la misma base de datos SQL Server** que la versión web, por
lo que ambas trabajan sobre los mismos datos.

## Requisitos

- Java 21 y Maven 3.9+ (o el wrapper de tu IDE).
- SQL Server accesible en `localhost:1433` con la base `centro_medico`.
  La forma más simple de tenerlo es levantar el `docker compose` de la raíz del
  repo, que publica SQL Server en `localhost:1433` justo para esto.

## Configuración

1. **Base de datos** — `src/main/resources/config.properties`:

   ```properties
   db.host=localhost
   db.port=1433
   db.name=centro_medico
   db.user=sa
   db.password=Rodrigo3%
   db.instance=
   ```

   Ajusta `db.password` (y `db.instance` si usas una instancia con nombre, p. ej.
   `SQLEXPRESS`) a tu SQL Server local. Debe coincidir con la contraseña del
   backend en `backend/src/main/resources/application.properties`.

2. **Imágenes** — `SGH.config` (en la carpeta `desktop/`) define la ruta de la
   carpeta `Images/`. Edita la línea `IMAGES =` con la ruta local a
   `desktop/src/main/resources/Images/`. Si el archivo falta, la app usa las
   imágenes embebidas en el classpath. **No borres `SGH.config`.**

## Ejecutar

```bash
cd desktop
mvn clean compile
mvn exec:java          # ejecuta pe.edu.uni.AplicativoCentroMedico
```

También puede abrirse y ejecutarse desde NetBeans (las vistas Swing se editan con
el GUI Builder / Matisse).

## Credenciales de prueba

Las mismas que la web (sembradas por el backend en `init_db.sql`):

| Rol | Usuario | Contraseña |
|-----|---------|-----------|
| Admin | `ADM001` | `adm123` |
| Doctor | `70123456` | `pass123` |
| Estudiante | `202000154A` | `1234` |
| Farmacia | `FAR001` | `far123` |

> Para la documentación completa del sistema (web + escritorio), capturas y
> despliegue, mira el [README de la raíz](../README.md).
