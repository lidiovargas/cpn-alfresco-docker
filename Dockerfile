# Use the official Ubuntu base image
FROM ubuntu:20.04

# Set the working directory to /opt
WORKDIR /opt

# Set the timezone environment variable
ENV TZ=America/Sao_Paulo
ENV LANG C.UTF-8
ENV TERM=screen-256color

# Install any required dependencies for your application
RUN apt-get update && \
    ln -sf /usr/share/zoneinfo/America/Sao_Paulo /etc/localtime && \
    apt-get install -y --no-install-recommends \
    gettext-base \
    language-pack-pt vim iputils-ping net-tools nmap curl htop expect \
    unzip wget ca-certificates openssl && \
    # Limpa o cache do apt para reduzir o tamanho da imagem
    rm -rf /var/lib/apt/lists/*

# Install Alfresco
ARG ALFRESCO_INSTALLER_URL
ARG ALFRESCO_INSTALLER_FILE
ENV ALFRESCO_INSTALLER_FILE=${ALFRESCO_INSTALLER_FILE}
COPY ${ALFRESCO_INSTALLER_URL}${ALFRESCO_INSTALLER_FILE} /tmp/
RUN chmod 0755 /tmp/$ALFRESCO_INSTALLER_FILE

# Variáveis de ambiente usadas em installer.exp
# Declare os argumentos de build que vêm do docker-compose.yml
ARG ALFRESCO_WEB_HOST 
ARG ALFRESCO_DB_HOST
ARG ALFRESCO_DB_PORT
ARG ALFRESCO_DB_NAME
ARG ALFRESCO_DB_USER
ENV ALFRESCO_WEB_HOST=${ALFRESCO_WEB_HOST}
ENV ALFRESCO_DB_HOST=${ALFRESCO_DB_HOST}
ENV ALFRESCO_DB_PORT=${ALFRESCO_DB_PORT}
ENV ALFRESCO_DB_NAME=${ALFRESCO_DB_NAME}
ENV ALFRESCO_DB_USER=${ALFRESCO_DB_USER}

COPY ./installer.exp /tmp/
RUN chmod 0755 /tmp/installer.exp
# Usamos o BuildKit para montar o segredo e exportá-lo como variável de ambiente
# apenas para a duração deste comando RUN. A senha não será salva na imagem.
RUN --mount=type=secret,id=db_password,dst=/run/secrets/installer_db_password \
    --mount=type=secret,id=alfresco_admin_password,dst=/run/secrets/installer_admin_password \
    export ALFRESCO_DB_PASS=$(cat /run/secrets/installer_db_password) && \
    export ALFRESCO_ADMIN_PASS=$(cat /run/secrets/installer_admin_password) && \
    # Interrompe o build se os segredos estiverem vazios, com uma mensagem de erro clara.
    : "${ALFRESCO_DB_PASS:?ERRO: O segredo 'db_password' não pode ser vazio. Verifique o arquivo ./secrets/postgres_password.txt}" && \
    : "${ALFRESCO_ADMIN_PASS:?ERRO: O segredo 'alfresco_admin_password' não pode ser vazio. Verifique o arquivo ./secrets/alfresco_admin_password.txt}" && \
    # A linha de depuração abaixo agora é opcional, mas pode ser mantida para confirmação visual.
    echo "DEBUG: Verificando variáveis... DB Pass set: ${ALFRESCO_DB_PASS:+true}, Admin Pass set: ${ALFRESCO_ADMIN_PASS:+true}" && \
    /tmp/installer.exp && \
    # Mantém uma cópia do arquivo original de configurçaões'.
    cp /opt/alfresco-community/tomcat/shared/classes/alfresco-global.properties /opt/alfresco-community/tomcat/shared/classes/alfresco-global.original.properties && \
    cp /opt/alfresco-community/tomcat/shared/classes/alfresco/web-extension/share-config-custom.xml /opt/alfresco-community/tomcat/shared/classes/alfresco/web-extension/share-config-custom.original.xml && \
    cp /opt/alfresco-community/tomcat/conf/server.xml /opt/alfresco-community/tomcat/conf/server.original.xml && \
    # Limpa os instaladores
    rm /tmp/installer.exp && rm /tmp/$ALFRESCO_INSTALLER_FILE

# Copy alfresco settings
COPY ./settings/alfresco-global.properties.template /opt/alfresco-community/tomcat/shared/classes/
COPY ./settings/server.template.xml /opt/alfresco-community/tomcat/conf/server.template.xml
COPY ./settings/logging/tomcat-logging.properties /opt/alfresco-community/tomcat/conf/logging.properties
COPY ./settings/solr4/archive/solrcore.properties /opt/alfresco-community/solr4/archive-SpacesStore/conf/solrcore.properties 
COPY ./settings/solr4/workspace/solrcore.properties /opt/alfresco-community/solr4/workspace-SpacesStore/conf/solrcore.properties
COPY ./settings/ctl.sh /opt/alfresco-community/tomcat/scripts/ctl.sh
COPY ./settings/setenv.sh /opt/alfresco-community/tomcat/bin/setenv.sh
COPY ./settings/share-config-custom.template.xml /opt/alfresco-community/tomcat/shared/classes/alfresco/web-extension/share-config-custom.template.xml

# Instala módulos AMP customizados (OOTBee Support Tools + JavaScript Console), pré-descompacta WARs
# e configura log4j (alfresco + share) para Console-only (stdout/stderr do Docker)
COPY ./amps/*.amp /opt/alfresco-community/amps/
COPY ./amps_share/*.amp /opt/alfresco-community/amps_share/
RUN /opt/alfresco-community/java/bin/java -jar /opt/alfresco-community/bin/alfresco-mmt.jar install /opt/alfresco-community/amps /opt/alfresco-community/tomcat/webapps/alfresco.war -directory -nobackup -force && \
    /opt/alfresco-community/java/bin/java -jar /opt/alfresco-community/bin/alfresco-mmt.jar install /opt/alfresco-community/amps_share /opt/alfresco-community/tomcat/webapps/share.war -directory -nobackup -force && \
    rm -rf /opt/alfresco-community/tomcat/webapps/alfresco /opt/alfresco-community/tomcat/webapps/share && \
    mkdir -p /opt/alfresco-community/tomcat/webapps/alfresco /opt/alfresco-community/tomcat/webapps/share && \
    unzip -qo /opt/alfresco-community/tomcat/webapps/alfresco.war -d /opt/alfresco-community/tomcat/webapps/alfresco && \
    unzip -qo /opt/alfresco-community/tomcat/webapps/share.war -d /opt/alfresco-community/tomcat/webapps/share && \
    sed -i 's/^log4j\.rootLogger=error, Console, File/log4j.rootLogger=error, Console/' \
      /opt/alfresco-community/tomcat/webapps/alfresco/WEB-INF/classes/log4j.properties \
      /opt/alfresco-community/tomcat/webapps/share/WEB-INF/classes/log4j.properties && \
    chmod +x /opt/alfresco-community/tomcat/scripts/ctl.sh

# Copia o novo script de entrypoint para a imagem
COPY entrypoint.sh /usr/local/bin/
# Garante que o script de entrypoint seja executável
RUN chmod +x /usr/local/bin/entrypoint.sh
# Define-o como o ponto de entrada para o contentor
ENTRYPOINT ["entrypoint.sh"]

# Executa Tomcat em foreground como PID 1 (logs em stdout/stderr + shutdown gracioso via SIGTERM)
CMD ["/bin/sh", "-c", "exec /opt/alfresco-community/tomcat/scripts/ctl.sh daemon"]