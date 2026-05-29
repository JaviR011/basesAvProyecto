#!/bin/bash
# ==========================================================
# Script: 00_A_crear_olap_desde_cero_COMENTADO.sh
# Propósito:
#   Automatizar la creación inicial de la base de datos OLAP.
#   Este script corresponde a la preparación de la instancia usada
#   para el proyecto final de Bases de Datos Avanzadas.
# Uso:
#   chmod +x 00_A_crear_olap_desde_cero_COMENTADO.sh
#   ./00_A_crear_olap_desde_cero_COMENTADO.sh
# ==========================================================

# Activa un modo estricto de ejecución:
# -e detiene el script si un comando falla.
# -u detiene el script si se usa una variable no definida.
# -o pipefail detecta errores dentro de tuberías de comandos.
set -euo pipefail

# Valida que el usuario actual sea oracle.
if [ "$(whoami)" != "oracle" ]; then
  # Muestra un mensaje de error si el script no se ejecuta con el usuario correcto.
  echo "ERROR: Ejecuta este script con usuario oracle."
  # Termina la ejecución con código de error.
  exit 1
# Cierra la condición de validación del usuario.
fi

# Define la ruta base de instalación de Oracle.
export ORACLE_BASE=/u01/app/oracle
# Define la ruta del Oracle Home, donde se encuentran binarios y archivos de configuración.
export ORACLE_HOME=/u01/app/oracle/product/19.3.0/dbhome_1
# Agrega la carpeta bin de Oracle al PATH para poder ejecutar sqlplus, lsnrctl, orapwd, etc.
export PATH=$ORACLE_HOME/bin:$PATH
# Define el identificador de la instancia Oracle que se va a crear.
export ORACLE_SID=OLAP

# Muestra en pantalla la ruta base de Oracle para evidencia.
echo "ORACLE_BASE=$ORACLE_BASE"
# Muestra en pantalla el Oracle Home para evidencia.
echo "ORACLE_HOME=$ORACLE_HOME"
# Muestra en pantalla el SID configurado para evidencia.
echo "ORACLE_SID=$ORACLE_SID"

# Verifica que exista la ruta ORACLE_HOME.
if [ ! -d "$ORACLE_HOME" ]; then
  # Muestra un mensaje de error con la ruta faltante.
  echo "ERROR: No existe ORACLE_HOME=$ORACLE_HOME"
  # Detiene el script porque no se puede continuar sin Oracle Home.
  exit 1
# Cierra la validación de ORACLE_HOME.
fi

# Verifica si ya existe el archivo system01.dbf de OLAP.
if [ -f "$ORACLE_BASE/oradata/OLAP/system01.dbf" ]; then
  # Informa que OLAP ya parece existir.
  echo "OLAP parece existir. No se recrea para evitar pérdida de datos."
  # Termina sin error para no sobrescribir archivos de una base existente.
  exit 0
# Cierra la validación de existencia previa de OLAP.
fi

# Crea el directorio de auditoría administrativa de OLAP.
mkdir -p "$ORACLE_BASE/admin/OLAP/adump"
# Crea el directorio histórico usado para dumps de procesos de fondo.
mkdir -p "$ORACLE_BASE/admin/OLAP/bdump"
# Crea el directorio para core dumps.
mkdir -p "$ORACLE_BASE/admin/OLAP/cdump"
# Crea el directorio para Data Pump dumps.
mkdir -p "$ORACLE_BASE/admin/OLAP/dpdump"
# Crea el directorio para archivos de parámetros.
mkdir -p "$ORACLE_BASE/admin/OLAP/pfile"
# Crea el directorio histórico de dumps de usuario.
mkdir -p "$ORACLE_BASE/admin/OLAP/udump"
# Crea el directorio de logs de configuración DBCA para OLAP.
mkdir -p "$ORACLE_BASE/cfgtoollogs/dbca/OLAP"
# Crea el directorio principal donde se almacenarán los datafiles de OLAP.
mkdir -p "$ORACLE_BASE/oradata/OLAP"
# Crea el directorio para archivos archivados de redo.
mkdir -p "$ORACLE_BASE/oradata/OLAP/arch"
# Crea el directorio de recuperación rápida para OLAP.
mkdir -p "$ORACLE_BASE/fast_recovery_area/OLAP"

# Crea el archivo de parámetros initOLAP.ora en el directorio dbs de Oracle.
cat > "$ORACLE_HOME/dbs/initOLAP.ora" <<'EOF'
# Define el formato de nombres para archivos archive log.
log_archive_format=ARC%S_%R.%T
# Define la ubicación donde se guardarán archivos archive log.
log_archive_dest=/u01/app/oracle/oradata/OLAP
# Define el tamaño de bloque de la base de datos en bytes.
db_block_size=8192
# Define cuántos bloques puede leer Oracle en una lectura multibloque.
db_file_multiblock_read_count=16
# Define cuántos procesos de cola de trabajos puede usar Oracle.
job_queue_processes=10
# Define las rutas de los archivos de control de la base.
control_files=("/u01/app/oracle/oradata/OLAP/control01.ctl",
"/u01/app/oracle/oradata/OLAP/control02.ctl",
"/u01/app/oracle/oradata/OLAP/control03.ctl")
# Define el área de recuperación rápida.
db_recovery_file_dest=/u01/app/oracle/fast_recovery_area
# Define el tamaño máximo del área de recuperación rápida.
db_recovery_file_dest_size=10G
# Define el número máximo de cursores abiertos por sesión.
open_cursors=300
# Define la ruta para core dumps.
core_dump_dest=/u01/app/oracle/admin/OLAP/cdump
# Define el dominio de la base de datos; en este caso queda vacío.
db_domain=""
# Define el nombre de la base de datos.
db_name=OLAP
# Define el tamaño objetivo de la SGA.
sga_target=372772160
# Define el número máximo de procesos.
processes=150
# Activa la administración automática de undo.
undo_management=AUTO
# Define el nombre del tablespace de undo.
undo_tablespace=UNDO
# Define la ruta de archivos de auditoría.
audit_file_dest=/u01/app/oracle/admin/OLAP/adump
# Permite autenticación remota con password file exclusivo.
remote_login_passwordfile=EXCLUSIVE
# Configura dispatcher para conexiones compartidas del servicio OLAPXDB.
dispatchers="(PROTOCOL=TCP) (SERVICE=OLAPXDB)"
# Define el tamaño objetivo de PGA.
pga_aggregate_target=16777216
EOF

# Crea el archivo de password para autenticación administrativa de la instancia OLAP.
orapwd file="$ORACLE_HOME/dbs/orapwOLAP" password="Betzabe123:)" entries=5 force=y

# Crea el directorio de configuración de red de Oracle si no existe.
mkdir -p "$ORACLE_HOME/network/admin"

# Si existe listener.ora, crea un respaldo antes de sobrescribirlo.
[ -f "$ORACLE_HOME/network/admin/listener.ora" ] && cp "$ORACLE_HOME/network/admin/listener.ora" "$ORACLE_HOME/network/admin/listener.ora.bak_$(date +%Y%m%d_%H%M%S)"

# Crea el archivo listener.ora con el listener local para OLAP.
cat > "$ORACLE_HOME/network/admin/listener.ora" <<EOF
LISTENER =
  (DESCRIPTION_LIST =
    (DESCRIPTION =
      (ADDRESS = (PROTOCOL = TCP)(HOST = localhost)(PORT = 1521))
    )
  )

SID_LIST_LISTENER =
  (SID_LIST =
    (SID_DESC =
      (GLOBAL_DBNAME = OLAP)
      (SID_NAME = OLAP)
      (ORACLE_HOME = $ORACLE_HOME)
    )
  )
EOF

# Si existe tnsnames.ora, crea un respaldo antes de sobrescribirlo.
[ -f "$ORACLE_HOME/network/admin/tnsnames.ora" ] && cp "$ORACLE_HOME/network/admin/tnsnames.ora" "$ORACLE_HOME/network/admin/tnsnames.ora.bak_$(date +%Y%m%d_%H%M%S)"

# Crea el archivo tnsnames.ora con alias de conexión.
cat > "$ORACLE_HOME/network/admin/tnsnames.ora" <<'EOF'
GBLDIP01 =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = pc-gbl.fi.unam)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = gbldip01.fi.unam)
    )
  )

GBLDIP02 =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = pc-gbl.fi.unam)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = gbldip02.fi.unam)
    )
  )

OLAP =
  (DESCRIPTION =
    (ADDRESS_LIST =
      (ADDRESS = (PROTOCOL = TCP)(HOST = localhost)(PORT = 1521))
    )
    (CONNECT_DATA =
      (SERVICE_NAME = OLAP)
    )
  )

LISTENER_OLAP =
  (ADDRESS = (PROTOCOL = TCP)(HOST = localhost)(PORT = 1521))
EOF

# Intenta detener el listener actual; si no estaba activo, el script no se detiene.
lsnrctl stop LISTENER || true
# Inicia el listener con la nueva configuración.
lsnrctl start LISTENER || true
# Prueba la conectividad del alias OLAP.
tnsping OLAP || true

# Informa que iniciará la creación de la base.
echo "Creando base OLAP. Esto puede tardar varios minutos."

# Abre SQLPlus como SYSDBA usando autenticación del sistema operativo.
sqlplus / as sysdba <<'SQL'
-- Muestra cada comando SQL ejecutado para facilitar la evidencia.
SET ECHO ON
-- Habilita salida de PL/SQL si algún script imprime mensajes.
SET SERVEROUTPUT ON
-- Si ocurre un error SQL, se detiene la ejecución y devuelve el código del error.
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Muestra el usuario actual dentro de SQLPlus.
SHOW USER;
-- Inicia la instancia OLAP en modo NOMOUNT usando el archivo initOLAP.ora.
STARTUP NOMOUNT PFILE='$ORACLE_HOME/dbs/initOLAP.ora';
-- Consulta el estado de la instancia; debe aparecer STARTED.
SELECT status FROM v$instance;

-- Crea físicamente la base de datos OLAP.
CREATE DATABASE OLAP
USER SYS IDENTIFIED BY "Betzabe123:)"
USER SYSTEM IDENTIFIED BY "Betzabe123:)"
MAXLOGFILES 32
MAXLOGMEMBERS 5
MAXDATAFILES 400
MAXINSTANCES 8
ARCHIVELOG
CHARACTER SET WE8ISO8859P15
NATIONAL CHARACTER SET AL16UTF16
EXTENT MANAGEMENT LOCAL
SYSAUX DATAFILE '/u01/app/oracle/oradata/OLAP/sysaux01.dbf' SIZE 200M REUSE
DATAFILE '/u01/app/oracle/oradata/OLAP/system01.dbf' SIZE 500M REUSE
LOGFILE
GROUP 1 ('/u01/app/oracle/oradata/OLAP/redo01.log') SIZE 5M,
GROUP 2 ('/u01/app/oracle/oradata/OLAP/redo02.log') SIZE 5M
DEFAULT TEMPORARY TABLESPACE TEMP TEMPFILE
'/u01/app/oracle/oradata/OLAP/temp01.dbf' SIZE 50M REUSE AUTOEXTEND ON NEXT 10M MAXSIZE UNLIMITED
UNDO TABLESPACE UNDO DATAFILE '/u01/app/oracle/oradata/OLAP/undo01.dbf'
SIZE 50M REUSE AUTOEXTEND ON NEXT 10M MAXSIZE UNLIMITED;

-- Valida el nombre, modo de apertura y modo de redo de la base.
SELECT name, open_mode, log_mode FROM v$database;
-- Valida que la instancia esté abierta.
SELECT status FROM v$instance;
-- Ejecuta catalog.sql para crear vistas y diccionario de datos básico.
@?/rdbms/admin/catalog.sql
-- Ejecuta catproc.sql para instalar paquetes PL/SQL del sistema.
@?/rdbms/admin/catproc.sql
-- Conecta como SYSTEM para construir objetos auxiliares de SQLPlus.
CONN system/"Betzabe123:)"
-- Ejecuta pupbld.sql, requerido para funcionalidad de SQLPlus.
@?/sqlplus/admin/pupbld.sql
-- Regresa a SYSDBA.
CONN / AS SYSDBA
-- Verifica nuevamente el estado final de la base.
SELECT name, open_mode, log_mode FROM v$database;
-- Verifica nuevamente el estado de la instancia.
SELECT status FROM v$instance;
-- Cierra la base de forma ordenada.
SHUTDOWN IMMEDIATE;
-- Sale de SQLPlus.
EXIT;
SQL

# Mensaje final de éxito del script.
echo "OLAP creada correctamente y cerrada."
