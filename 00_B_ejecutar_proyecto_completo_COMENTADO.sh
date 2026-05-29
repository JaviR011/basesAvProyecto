#!/bin/bash
# ==========================================================
# Script: 00_B_ejecutar_proyecto_completo_COMENTADO.sh
# Propósito:
#   Ejecutar todos los scripts del proyecto final una vez que
#   la base OLAP ya fue creada con el script 00A.
# Uso:
#   chmod +x 00_B_ejecutar_proyecto_completo_COMENTADO.sh
#   ./00_B_ejecutar_proyecto_completo_COMENTADO.sh
# ==========================================================

# Activa modo estricto:
# -e detiene el script si algún comando falla.
# -u evita usar variables no definidas.
# -o pipefail detecta errores en tuberías.
set -euo pipefail

# Verifica que el usuario del sistema operativo sea oracle.
if [ "$(whoami)" != "oracle" ]; then
  # Muestra error si se ejecuta con otro usuario.
  echo "ERROR: Ejecuta este script con usuario oracle."
  # Termina la ejecución con error.
  exit 1
# Cierra la validación del usuario.
fi

# Cambia al directorio donde se encuentra el script.
cd "$(dirname "$0")"

# Carga las variables de entorno de Oracle.
source scripts/00_env_oracle.sh

# Muestra mensaje informativo de inicio de fase administrativa.
echo "=========================================================="
# Indica que se abrirá OLAP y se crearán tablespaces, usuarios y roles.
echo " Abriendo OLAP y creando base lógica del proyecto"
# Cierra visualmente el encabezado en terminal.
echo "=========================================================="

# Entra a SQLPlus como SYSDBA para ejecutar tareas administrativas.
sqlplus / as sysdba <<'SQL'
-- Permite continuar si STARTUP falla porque la base ya está abierta.
WHENEVER SQLERROR CONTINUE
-- Intenta iniciar la base de datos OLAP.
STARTUP;
-- A partir de este punto, si ocurre un error SQL, el script se detiene.
WHENEVER SQLERROR EXIT SQL.SQLCODE
-- Valida que la base esté abierta y en modo correcto.
SELECT name, open_mode, log_mode FROM v$database;
-- Ejecuta el script de validación inicial de instancia y parámetros.
@scripts/01_sys_inicio_validacion.sql
-- Ejecuta el script que crea tablespaces, usuarios y roles del proyecto.
@scripts/02_sys_tablespaces_usuarios_roles.sql
-- Sale de SQLPlus.
EXIT;
SQL

# Muestra mensaje informativo de segunda fase.
echo "=========================================================="
# Indica que se crearán objetos del esquema de aplicación.
echo " Creando esquema, datos, vistas, triggers y permisos"
# Cierra visualmente el encabezado en terminal.
echo "=========================================================="

# Entra a SQLPlus como usuario dueño del proyecto.
sqlplus PROYECTO_BDA/Owner123 <<'SQL'
-- Si ocurre un error SQL, se detiene la ejecución.
WHENEVER SQLERROR EXIT SQL.SQLCODE
-- Crea las tablas principales: departamentos, roles, empleados y auditoría.
@scripts/03_owner_esquema_objetos.sql
-- Inserta 50,000 registros simulados mediante PL/SQL.
@scripts/04_owner_datos_50000.sql
-- Crea vistas, triggers de control y trigger de auditoría.
@scripts/05_owner_vistas_triggers_auditoria.sql
-- Otorga permisos a roles para implementar DAC/RBAC.
@scripts/06_owner_grants_objetos.sql
-- Ejecuta pruebas de desempeño antes/después con EXPLAIN PLAN y DBMS_XPLAN.
@scripts/08_performance_before_after.sql
-- Ejecuta consultas de almacenamiento y mantenimiento de índices.
@scripts/09_storage_maintenance.sql
-- Sale de SQLPlus.
EXIT;
SQL

# Muestra mensaje informativo de tercera fase.
echo "=========================================================="
# Indica que se ejecutará monitoreo y Advisor como SYSDBA.
echo " Ejecutando Advisor y monitoreo como SYSDBA"
# Cierra visualmente el encabezado en terminal.
echo "=========================================================="

# Entra nuevamente a SQLPlus como SYSDBA.
sqlplus / as sysdba <<'SQL'
-- Si ocurre un error SQL, se detiene la ejecución.
WHENEVER SQLERROR EXIT SQL.SQLCODE
-- Consulta parámetros críticos, uso de tablespaces, datafiles y Advisor.
@scripts/10_advisor_monitoring.sql
-- Sale de SQLPlus.
EXIT;
SQL

# Muestra mensaje final de éxito.
echo "Proyecto ejecutado."
# Indica que falta ejecutar la demo de seguridad por separado.
echo "Para demo de seguridad:"
# Muestra el comando para entrar como SYSDBA.
echo "sqlplus / as sysdba"
# Muestra el comando para ejecutar el script de pruebas de roles.
echo "@scripts/07_demo_pruebas_acceso.sql"
