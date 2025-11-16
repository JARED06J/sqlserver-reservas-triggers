/*===============================================================
    Archivo: reservas_triggers.sql
    Autor: JaredDev
    Descripción:
        Conjunto de triggers del módulo de Reservaciones.
        Mantienen la integridad de disponibilidad de sitios
        ante operaciones INSERT, UPDATE y DELETE.

    Base de Datos: (nombre si quieres)
    Fecha: (fecha actual)

    Notas:
    - Incluye triggers para mantener sincronizada la tabla
      DisponibilidadSitios.
    - Cada trigger aplica validaciones de negocio para evitar
      sobre-reservas o inconsistencias.

===============================================================*/

/*===============================================================
    TRIGGER: TR_Reservas_Delete_LiberarDisponibilidad
    ACCIÓN: AFTER DELETE
===============================================================*/

IF OBJECT_ID('TR_Reservas_Delete_LiberarDisponibilidad', 'TR') IS NOT NULL
    DROP TRIGGER TR_Reservas_Delete_LiberarDisponibilidad;
GO

CREATE TRIGGER TR_Reservas_Delete_LiberarDisponibilidad
ON RESERVACIONES
AFTER DELETE
AS
BEGIN
	SET NOCOUNT ON;

	-- Declaración de variables

	DECLARE
	@IdReserva int,
	@IdSitio int,
	@FechaInicio date,
	@FechaFin date,
	@ErrorNumber int = NULL,
	@ErrorMessage varchar(255) = NULL,
	@ErrorState int = NULL;

	-- Obtener información de la reserva eliminada

	SELECT 
	@IdReserva = D.id_reservacion,
	@IdSitio = D.id_sitio,
	@FechaInicio = D.fecha_inicio,
	@FechaFin = D.fecha_fin
	FROM DELETED D;

	BEGIN TRY
	-- Validar que el sitio estaba realmente reservado

		if not exists(select 1 from DisponibilidadSitios WHERE IdSitio = @IdSitio and Fecha BETWEEN @FechaInicio and @FechaFin and Estado = 'Reservado' )
		BEGIN
			RAISERROR('El sitio no está reservado en las fechas indicadas.', 16,1);
			ROLLBACK;
			RETURN;
		END

		 -- Liberar el sitio en las fechas correspondientes
		 UPDATE DisponibilidadSitios SET Estado = 'Disponible', IdReserva = NUll
		WHERE IdSitio = @IdSitio
		AND Fecha Between @FechaInicio and @FechaFin;
	END TRY
	BEGIN CATCH
		SET @ErrorNumber = ERROR_NUMBER();
		SET @ErrorMessage = ERROR_MESSAGE();
		SET @ErrorState = ERROR_STATE();

		THROW @ErrorNumber, @ErrorMessage, @ErrorState;
	END CATCH
END;
GO
/*===============================================================
    TRIGGER: TR_Reservas_UpdateDisponibilidad
    ACCIÓN: AFTER UPDATE
===============================================================*/
IF OBJECT_ID('TR_Reservas_UpdateDisponibilidad', 'TR') IS NOT NULL
    DROP TRIGGER TR_Reservas_UpdateDisponibilidad;
GO


CREATE TRIGGER TR_Reservas_UpdateDisponibilidad
ON RESERVACIONES
AFTER UPDATE
AS
BEGIN
	SET NOCOUNT ON;

	-- Declaración de variables

	DECLARE
	@IdReserva int,
	@IdSitio_Anterior int,
	@IdSitio_Nuevo int,
	@FechaInicio_Anterior date,
	@FechaFin_Anterior date,
	@Fecha_Inicio_Nueva date,
	@Fecha_Fin_Nueva date,
	@ErrorNumber int = null,
	@ErrorMessage varchar(255),
	@ErrorState int;

	-- Información de la reserva antes de la actualización
	SELECT
	@IdReserva = D.id_reservacion,
	@IdSitio_Anterior = D.id_sitio,
	@FechaInicio_Anterior = D.fecha_inicio,
	@FechaFin_Anterior = D.fecha_fin
	FROM deleted D;

	-- Información de la reserva después de la actualización
	SELECT 
	@IdSitio_Nuevo = I.id_sitio,
	@Fecha_Inicio_Nueva = I.fecha_inicio,
	@Fecha_Fin_Nueva = I.fecha_fin
	FROM Inserted I

	BEGIN TRY

		-- Liberar el sitio anterior
		UPDate DisponibilidadSitios 
		Set Estado = 'Disponible', IdReserva = NULL
		WHERE IdSitio = @IdSitio_Anterior
		AND FECHA BETWEEN @FechaInicio_Anterior AND @FechaFin_Anterior;

		-- Validar disponibilidad del sitio nuevo
		if exists(SELECT 1 FROM DISPONIBILIDADSITIOS WHERE IdSitio = @IdSitio_Nuevo and Fecha between @Fecha_Inicio_Nueva and @Fecha_Fin_Nueva and estado = 'Reservado')
		BEGIN
			RAISERROR('El sitio ya está reservado en las nuevas fechas indicadas,',16,1);
			ROLLBACK;
			RETURN;
		END

		-- Reservar el sitio nuevo
		UPDATE DisponibilidadSitios 
		SET Estado = 'Reservado', IdReserva = @IdReserva
		WHERE IdSitio = @IdSitio_Nuevo
		AND FECHA BETWEEN @Fecha_Inicio_Nueva and @Fecha_Fin_Nueva

		PRINT('Reserva modificada exitosamente.');

	END TRY
	BEGIN CATCH
		set @ErrorNumber = ERROR_NUMBER();
		SET @ErrorMessage = ERROR_MESSAGE();
		SET @ErrorState = ERROR_STATE();

		THROW @ErrorNumber, @ErrorMessage, @ErrorState;
	END CATCH
END;
go

/*===============================================================
    TRIGGER: TR_Reservas_Insert_UpdateDisponibilidad
    ACCIÓN: AFTER INSERT
===============================================================*/

IF OBJECT_ID('TR_Reservas_Insert_UpdateDisponibilidad', 'TR') IS NOT NULL
    DROP TRIGGER TR_Reservas_Insert_UpdateDisponibilidad;
GO

CREATE TRIGGER TR_Reservas_Insert_UpdateDisponibilidad
ON RESERVACIONES
AFTER INSERT
AS
BEGIN
	SET NOCOUNT ON;

	-- Declaración de variables
	DECLARE 
	@IdReserva int,
	@IdSitio int,
	@FechaInicio date,
	@FechaFin date,
	@ErrorNumber int = null,
	@ErrorMessage varchar(255) = null,
	@ErrorState int = null;

	 -- Información de la reserva insertada
	SELECT 
	@IdReserva = i.id_reservacion,
	@IdSitio = i.id_sitio,
	@FechaInicio = i.fecha_inicio,
	@FechaFin = i.fecha_fin
	FROM inserted I;
	begin try
		-- Validar que no haya conflicto de fechas
		if exists(select 1 from DisponibilidadSitios WHERE IdSitio = @IdSitio and Fecha BETWEEN @FechaInicio and @FechaFin and Estado = 'Reservado' )
		BEGIN
			RAISERROR('El sitio ya está ocupado en alguna de las fechas indicadas.', 16,1);
			ROLLBACK;
			RETURN;
		END

		 -- Reservar el sitio
		UPDATE DisponibilidadSitios SET Estado = 'Reservado', IdReserva = @IdReserva
		WHERE IdSitio = @IdSitio
		AND Fecha Between @FechaInicio and @FechaFin;

		PRINT('Disponibilidad actualizada con éxito la nueva reserva')
	end try
	begin catch
		Set @ErrorNumber = ERROR_NUMBER();
		SET @ErrorMessage = ERROR_MESSAGE();
		SET @ErrorState = ERROR_STATE();


		THROW @ErrorNumber, @ErrorMessage, @ErrorState;
	end catch
END;
go