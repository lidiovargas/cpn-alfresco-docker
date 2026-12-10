#!/bin/sh
# Este script é executado como o ponto de entrada do contentor.

# 'set -e' garante que o script falhe imediatamente se um comando falhar.
set -e

# 1. Lê o segredo da senha do banco de dados e exporta-o como uma variável de ambiente.
# A verificação ':?' garante que o script falhe se o segredo não for encontrado.
export ALFRESCO_DB_PASS=$(cat /run/secrets/db_password)
: "${ALFRESCO_DB_PASS:?ERRO: O segredo 'db_password' não foi encontrado em /run/secrets/db_password}"


### TEMPLATE alfresco-global.properties | transformando variáveis de ambiente em texto
# 2. Define os caminhos para o template e o arquivo de configuração final.
TEMPLATE_FILE="/opt/alfresco-community/tomcat/shared/classes/alfresco-global.properties.template"
CONFIG_FILE="/opt/alfresco-community/tomcat/shared/classes/alfresco-global.properties"

# 3. Usa 'envsubst' para substituir as variáveis de ambiente no template e criar o arquivo de configuração final.
# 'envsubst' é parte do pacote 'gettext-base', que já está incluído na imagem base do ubuntu.
echo "Gerando ${CONFIG_FILE} a partir do template..."
envsubst < "${TEMPLATE_FILE}" > "${CONFIG_FILE}"


### TEMPLATE share-config-custom.xml | transformando variáveis de ambiente em texto
# 2. Define os caminhos para o template e o arquivo de configuração final.
TEMPLATE_FILE="/opt/alfresco-community/tomcat/shared/classes/alfresco/web-extension/share-config-custom.template.xml"
CONFIG_FILE="/opt/alfresco-community/tomcat/shared/classes/alfresco/web-extension/share-config-custom.xml"

# 3. Usa 'envsubst' para substituir as variáveis de ambiente no template e criar o arquivo de configuração final.
# 'envsubst' é parte do pacote 'gettext-base', que já está incluído na imagem base do ubuntu.
echo "Gerando ${CONFIG_FILE} a partir do template..."
envsubst < "${TEMPLATE_FILE}" > "${CONFIG_FILE}"


### TEMPLATE server.xml | transformando variáveis de ambiente em texto
# 2. Define os caminhos para o template e o arquivo de configuração final.
TEMPLATE_FILE="/opt/alfresco-community/tomcat/conf/server.template.xml"
CONFIG_FILE="/opt/alfresco-community/tomcat/conf/server.xml"

# 3. Usa 'envsubst' para substituir as variáveis de ambiente no template e criar o arquivo de configuração final.
# 'envsubst' é parte do pacote 'gettext-base', que já está incluído na imagem base do ubuntu.
echo "Gerando ${CONFIG_FILE} a partir do template..."
envsubst < "${TEMPLATE_FILE}" > "${CONFIG_FILE}"


# 'exec "$@"' executa o comando original que foi passado para o contentor
# (neste caso, o CMD do seu Dockerfile). É crucial usar 'exec' para que
# o processo principal do Alfresco/Tomcat se torne o processo PID 1.
echo "Iniciando o processo principal do Alfresco..."
exec "$@"