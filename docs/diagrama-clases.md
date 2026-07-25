# Diagrama de clases — modelo de dominio

Modelo real del sistema (deriva del esquema en
[`backend/src/main/resources/init_db.sql`](../backend/src/main/resources/init_db.sql)).
Refleja los **cuatro roles**, el agendamiento sobre *slots*, la atención con
diagnósticos **CIE-10** y el flujo receta → farmacia → stock.

```mermaid
classDiagram
    direction LR

    class Rol {
        <<enumeration>>
        ESTUDIANTE
        DOCTOR
        ADMIN
        FARMACIA
    }

    class Usuario {
        +String id
        +String password
        +Rol rol
        +boolean eliminado
    }
    class Estudiante {
        +String nombre
        +int edad
        +String carrera
        +String email
    }
    class Doctor {
        +String nombre
        +String especialidad
        +String consultorio
        +boolean activo
    }
    class Administrador {
        +String nombre
    }
    class FarmaciaUsuario {
        +String nombre
    }

    class DisponibilidadDoctor {
        +int id
        +String diaSemana
        +String horaInicio
        +String horaFin
    }
    class Slot {
        +int id
        +String diaSemana
        +String horaInicio
        +String horaFin
        +boolean disponible
    }
    class Cita {
        +int id
        +String motivo
        +EstadoCita estado
    }
    class AtencionCita {
        +int id
        +String diagnostico
        +String comentarios
        +DateTime fechaAtencion
    }
    class Receta {
        +int id
        +EstadoReceta estado
    }
    class RecetaDetalle {
        +int id
        +String dosis
        +String duracion
    }
    class Medicamento {
        +String id
        +String nombre
        +int stock
        +String tipo
    }
    class CodigoCie {
        +int id
        +String codigo
        +String descripcion
    }
    class AtencionDiagnostico {
        +int id
        +String observacion
    }
    class MovimientoStock {
        +int id
        +String tipoMovimiento
        +int cantidad
        +int stockResultante
        +String motivo
        +DateTime fecha
    }

    class EstadoCita {
        <<enumeration>>
        PENDIENTE
        ATENDIDA
        CANCELADA
    }
    class EstadoReceta {
        <<enumeration>>
        PENDIENTE
        ENTREGADA
    }

    Usuario <|-- Estudiante
    Usuario <|-- Doctor
    Usuario <|-- Administrador
    Usuario <|-- FarmaciaUsuario

    Doctor "1" --> "0..*" DisponibilidadDoctor : publica
    DisponibilidadDoctor "1" --> "0..*" Slot : genera
    Estudiante "1" --> "0..*" Cita : agenda
    Doctor "1" --> "0..*" Cita : atiende
    Slot "1" --> "0..1" Cita : reservado por

    Cita "1" --> "0..1" AtencionCita : produce
    AtencionCita "1" --> "0..*" AtencionDiagnostico : registra
    AtencionDiagnostico "*" --> "1" CodigoCie : usa
    AtencionCita "1" --> "0..1" Receta : emite
    Receta "1" --> "1..*" RecetaDetalle : contiene
    RecetaDetalle "*" --> "1" Medicamento : indica
    Medicamento "1" --> "0..*" MovimientoStock : audita
```

## Notas de diseño

- **Herencia por tabla**: `usuarios` guarda credenciales y rol; cada rol
  (`estudiantes`, `doctores`, `administradores`, `farmacia_usuarios`) extiende a
  `Usuario` compartiendo la misma clave primaria (`id`).
- Un **Slot** libre (`disponible = 1`) se bloquea al reservarse una `Cita`.
- La **AtenciónCita** es única por cita; de ella cuelgan los diagnósticos
  (CIE-10) y, opcionalmente, una **Receta**.
- Entregar una receta descuenta stock y deja traza en **MovimientoStock**
  (`ENTRADA` / `SALIDA`).
