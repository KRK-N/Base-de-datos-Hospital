"""Configuración de la conexión a SQL Server.

Puedes editar los valores por defecto aquí o definir variables de entorno
con el mismo nombre (DB_SERVER, DB_NAME, DB_USER, DB_PASSWORD, DB_DRIVER).
"""
import os

# Instancia de SQL Server. Ejemplos:
#   "localhost"               -> instancia predeterminada
#   "localhost\\SQLEXPRESS"   -> SQL Server Express
#   "localhost,1433"          -> Docker / puerto explícito
DB_SERVER = os.getenv("DB_SERVER", "localhost")
DB_NAME = os.getenv("DB_NAME", "HospitalDB")

# Si DB_USER queda vacío se usa autenticación de Windows (Trusted_Connection).
DB_USER = os.getenv("DB_USER", "")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

# Si queda vacío se elige automáticamente el driver ODBC más reciente instalado.
DB_DRIVER = os.getenv("DB_DRIVER", "")

# Clave para firmar la cookie de sesión. Cámbiala si publicas la app.
SECRET_KEY = os.getenv("SECRET_KEY", "hospitaldb-clave-de-desarrollo")

# Muestra en la pantalla de login una lista de usuarios de prueba y su
# contraseña. Ponlo en False para la versión final.
MOSTRAR_ACCESOS_DEMO = os.getenv("MOSTRAR_ACCESOS_DEMO", "1") == "1"
CONTRASENA_DEMO = "Hospital2026!"
