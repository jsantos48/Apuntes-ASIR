USE bd_auditoria;
/* Ejercicio de práctica: Listado de Administradores (sp_listar_admins)
Enunciado: Crea un procedimiento almacenado llamado sp_listar_admins() que recorra mediante un CURSOR la tabla usuarios_app filtrando únicamente los usuarios cuyo tipo sea 'ADMIN'.

Lo que debe hacer dentro: Guarda en una tabla temporal (tmp_admins) el texto formateado: 'Administrador: [usuario] - Estado: [estado]' y muéstralo al final en un único SELECT. */

DELIMITER // 

DROP PROCEDURE IF EXISTS sp_listar_admins //

CREATE PROCEDURE sp_listar_admins()
BEGIN
	DECLARE v_usuario VARCHAR(50);
    DECLARE v_estado VARCHAR (10);
    DECLARE fin INT DEFAULT 0;
    
    DECLARE cur_usuarios CURSOR FOR
		SELECT usuario, estado 
        FROM usuarios_app
		WHERE tipo = 'ADMIN';
        
	DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = 1;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_admins (
		resultado VARCHAR(100)
    );
    
    DELETE FROM tmp_admins;
    
    OPEN cur_usuarios;
    
    bucle: LOOP
		FETCH cur_usuarios INTO v_usuario, v_estado;
        
		IF fin = 1 THEN
			LEAVE bucle;
		END IF;
        
		INSERT INTO tmp_admins (resultado) 
        VALUES (
			CONCAT('Administrador: ', IFNULL(v_usuario, 'Desconocido'),' - Estado: ', IFNULL(v_estado, 'Ninguno'))
        );
        
        END LOOP bucle;
        
        CLOSE cur_usuarios;
        
        SELECT resultado AS 'Listado usuarios' 
        FROM tmp_admins;
END //

DELIMITER ;

SET SQL_SAFE_UPDATES = 0;
CALL sp_listar_admins();

USE bd_auditoria;
DROP PROCEDURE IF EXISTS sp_calcular_total_dias_conexion;

DELIMITER //

CREATE PROCEDURE sp_calcular_total_dias_conexion (OUT p_total_dias INT)
BEGIN
    DECLARE v_dias INT;
    DECLARE v_acumulado INT DEFAULT 0;
    DECLARE v_fin INT DEFAULT FALSE;

    DECLARE c_logs CURSOR FOR
        SELECT dias_conexion FROM logs_conexiones;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    OPEN c_logs;

    bucle_suma: LOOP
        FETCH c_logs INTO v_dias;

        IF v_fin THEN
            LEAVE bucle_suma;
        END IF;

        SET v_acumulado = v_acumulado + IFNULL(v_dias, 0);
    END LOOP bucle_suma;

    CLOSE c_logs;

    SET p_total_dias = v_acumulado;
END //

DELIMITER ;

-- Comando de verificación
CALL sp_calcular_total_dias_conexion(@total_dias);
SELECT @total_dias AS Total_Dias_Conectados_Sistema;

USE bd_auditoria;
DROP PROCEDURE IF EXISTS sp_actualizar_estado_por_inactividad;

DELIMITER //

CREATE PROCEDURE sp_actualizar_estado_por_inactividad()
BEGIN
    DECLARE v_id INT;
    DECLARE v_ultimo_login DATE;
    DECLARE v_fin INT DEFAULT FALSE;

    DECLARE c_usuarios_inactivos CURSOR FOR
        SELECT id, ultimo_login FROM usuarios_app;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    OPEN c_usuarios_inactivos;

    bucle_modificacion: LOOP
        FETCH c_usuarios_inactivos INTO v_id, v_ultimo_login;

        IF v_fin THEN
            LEAVE bucle_modificacion;
        END IF;

        IF v_ultimo_login IS NULL OR v_ultimo_login < DATE_SUB(CURDATE(), INTERVAL 60 DAY) THEN
            UPDATE usuarios_app
            SET estado = 'INACTIVO'
            WHERE id = v_id;
        END IF;
    END LOOP bucle_modificacion;

    CLOSE c_usuarios_inactivos;
END //

DELIMITER ;

-- Comando de verificación
CALL sp_actualizar_estado_por_inactividad();
SELECT id, usuario, estado, ultimo_login FROM usuarios_app;