# Triggers del módulo de Reservaciones

Este directorio contiene los triggers responsables de mantener
la integridad de la disponibilidad de sitios en el sistema.

## Objetivo
Evitar sobre-reservas y mantener coherencia entre:
- RESERVACIONES
- DISPONIBILIDADSITIOS

## Triggers incluidos
1. TR_Reservas_Delete_LiberarDisponibilidad (AFTER DELETE)
2. TR_Reservas_UpdateDisponibilidad (AFTER UPDATE)
3. TR_Reservas_Insert_UpdateDisponibilidad (AFTER INSERT)

## Reglas de negocio cubiertas
- Liberar disponibilidad al eliminar una reserva
- Reasignar fechas y disponibilidad al modificar una reserva
- Validar conflictos de disponibilidad al insertar nuevas reservas

## Instalación
Ejecutar el archivo `reservas_triggers.sql` en el esquema de la base de datos.
