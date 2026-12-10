USE datashield_db;

/* 1. Crea una función llamada incidencias_pendientes_usuario que reciba el ID de un usuario 
y devuelva el número total de incidencias en estado 'pendiente' que pertenecen a los 
sistemas de los que es responsable. */

DELIMITER //

DROP FUNCTION IF EXISTS incidencias_pendientes_usuario //

CREATE FUNCTION incidencias_pendientes_usuario(id_user INT)
RETURNS INT
READS SQL DATA
BEGIN
	DECLARE total INT;
    
    SELECT COUNT(*) INTO total
	FROM incidencias inci
		JOIN sistemas sist ON inci.sistema_id = sist.id_sistema
	WHERE id_user = sist.responsable
		AND estado = 'pendiente';
    
    RETURN total;
END //

DELIMITER ;

SELECT id_usuario, nombre, incidencias_pendientes_usuario(id_usuario) AS incidencias_pendientes
FROM usuarios;

/* 2. Crea una función llamada email_responsable_sistema que reciba el ID de un sistema 
y devuelva el correo electrónico (email) del usuario responsable de ese sistema. 
Si el sistema no tiene ningún responsable asignado (o no existe), debe devolver el texto 
'Sin email asignado'. */

DELIMITER //

DROP FUNCTION IF EXISTS email_responsable_sistema //

CREATE FUNCTION email_responsable_sistema(id_sist INT)
RETURNS VARCHAR(200)
READS SQL DATA
BEGIN
    DECLARE email_responsable VARCHAR(200) DEFAULT 'Sin email asignado';
    
    SELECT usu.email INTO email_responsable
    FROM usuarios usu
        JOIN sistemas sist ON sist.responsable = usu.id_usuario
    WHERE sist.id_sistema = id_sist;
        
    RETURN email_responsable;
END //

DELIMITER ;

SELECT id_sistema, nombre_sistema, email_responsable_sistema(id_sistema) AS email_responsable
FROM sistemas;

/* Crea una función llamada carga_trabajo_usuario que reciba el ID de un usuario (INT) y devuelva un 
texto (VARCHAR(50)) indicando su nivel de carga según el número de incidencias abiertas (en estado 
'pendiente' o 'en curso') que tengan los sistemas a su cargo: 
	Si tiene 0 incidencias abiertas, debe devolver 'Libre'.
	Si tiene 1 o 2 incidencias abiertas, debe devolver 'Carga normal'.
	Si tiene 3 o más incidencias abiertas, debe devolver 'Sobrecargado'. */
    
DELIMITER //

DROP FUNCTION IF EXISTS carga_trabajo_usuario //

CREATE FUNCTION carga_trabajo_usuario(id_user INT)
RETURNS VARCHAR(50)
READS SQL DATA
BEGIN
	DECLARE total INT;
    
    SELECT COUNT(*) INTO total
    FROM incidencias inci
		JOIN sistemas sis ON inci.sistema_id = sis.id_sistema
	WHERE id_user = sis.responsable
		AND estado IN ('pendiente', 'en curso');
    
    IF total = 0 THEN 
		RETURN 'Libre';
	ELSEIF total <= 2 THEN
		RETURN 'Carga normal';
	ELSE
		RETURN 'Sobrecargado';
	END IF;
    
	RETURN nivel_carga;
END //

DELIMITER ;

SELECT id_usuario, nombre, carga_trabajo_usuario(id_usuario) AS nivel_carga_trabajo
FROM usuarios;