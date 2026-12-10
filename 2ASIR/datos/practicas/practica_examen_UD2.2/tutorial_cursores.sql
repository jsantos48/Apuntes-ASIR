USE bd_auditoria;
DELIMITER //

DROP PROCEDURE IF EXISTS sp_demo_cursor //

CREATE PROCEDURE sp_demo_cursor()
BEGIN
    -- =========================================================================
    -- PASO 1: Declarar las variables (El "cubo" donde guardas los datos)
    -- =========================================================================
    -- Aquí guardarás temporalmente el dato de la fila que estés leyendo en ese instante
    DECLARE v_usuario VARCHAR(50);
    
    -- Esta variable actúa como un interruptor (0 = quedan filas, 1 = ya no hay más filas)
    DECLARE fin INT DEFAULT 0;

    -- =========================================================================
    -- PASO 2: Declarar el CURSOR (La consulta que va a recorrer)
    -- =========================================================================
    -- OJO: Aquí NO se ejecuta todavía el SELECT, solo se define qué filas va a traer
    DECLARE cur_usuarios CURSOR FOR 
        SELECT usuario FROM usuarios_app;

    -- =========================================================================
    -- PASO 3: Declarar el HANDLER (El freno de emergencia para no entrar en bucle infinito)
    -- =========================================================================
    -- Cuando el cursor intente leer una fila y vea que ya se acabó la tabla (NOT FOUND),
    -- SQL disparará automáticamente esto y cambiará 'fin' a 1.
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = 1;

    -- =========================================================================
    -- PASO 4 (NUEVO): Crear y limpiar la TABLA TEMPORAL (Evita el Error #2014)
    -- =========================================================================
    -- Si hacemos un SELECT dentro del bucle, phpMyAdmin se desincroniza (Error #2014)
    -- porque recibe muchos paquetes sueltos en lugar de uno solo.
    -- Esta tabla vive en memoria RAM solo durante tu sesión actual y sirve como "bandeja"
    -- para ir acumulando todas las filas antes de mostrarlas juntas al final.
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_demo (
        resultado VARCHAR(100)
    );
    
    -- Vaciamos la tabla temporal por si ejecutaste el procedimiento antes en esta misma
    -- sesión, evitando así que se mezclen o dupliquen resultados antiguos con los nuevos.
    DELETE FROM tmp_demo;

    -- =========================================================================
    -- PASO 5: Abrir el cursor y empezar el bucle (La cinta transportadora)
    -- =========================================================================
    OPEN cur_usuarios; -- Aquí SÍ se ejecuta el SELECT y se carga en memoria

    bucle: LOOP
        -- FETCH saca la SIGUIENTE fila de la cinta y mete el dato en tu variable
        FETCH cur_usuarios INTO v_usuario;

        -- Si al hacer FETCH ya no quedaban filas, el HANDLER puso 'fin = 1'. Salimos del bucle:
        IF fin = 1 THEN
            LEAVE bucle;
        END IF;

        -- --- AQUÍ VA TU LÓGICA PARA ESA FILA CONCRETA ---
        -- En lugar de sacarlo por pantalla con SELECT, lo guardamos en la tabla temporal.
        -- Además usamos IFNULL por buena práctica: si v_usuario fuera NULL, CONCAT no
        -- anularía toda la frase convirtiéndola en NULL.
        INSERT INTO tmp_demo (resultado)
        VALUES (CONCAT('Leyendo usuario: ', IFNULL(v_usuario, 'Desconocido')));
        -- ------------------------------------------------

    END LOOP bucle;

    -- =========================================================================
    -- PASO 6: Cerrar el cursor (Liberar la memoria del servidor)
    -- =========================================================================
    CLOSE cur_usuarios;

    -- =========================================================================
    -- PASO 7 (NUEVO): Mostrar el resultado final en un único SELECT
    -- =========================================================================
    -- Ahora que el cursor está cerrado y todas las filas están en la bandeja,
    -- enviamos una única respuesta limpia al cliente (phpMyAdmin / Workbench).
    SELECT resultado AS `Listado de Usuarios` FROM tmp_demo;

END //

DELIMITER ;

-- Ejecución:
CALL sp_demo_cursor();