## Volumes

Crie um volume do docker para a base de dados

```bash
docker volume create alfresco2017_db_data
```

> NOTA: Por que criar volumes externos ao docker-compose?
> Para o seu volume da base de dados do Alfresco (alfresco_db_data),
> que contém 2.2TB de dados de produção restaurados, usar :
> `external: true` não é apenas recomendado,
> é a única abordagem profissionalmente segura.

# Compatibilidade dump .sql

O seu arquivo de backup (.sql) não foi criado em um ambiente simples. Ele foi criado em um ambiente
que tinha pelo menos dois usuários (roles) importantes:

O superusuário postgres, que era o dono de objetos de sistema e esquemas.

O usuário da aplicação alfresco, que era o dono das tabelas específicas da aplicação.

Quando você tenta restaurar, o script precisa que ambos os usuários existam no novo banco de dados.
Ao seguir minha instrução anterior, nós criamos o postgres, mas o alfresco continuou faltando.

A solução não é editar o seu arquivo .sql de 4GB. A solução é usar um recurso poderoso do diretório initdb.d: ele também executa scripts shell (.sh).

Vamos criar um pequeno script que será executado antes do seu .sql para criar o usuário alfresco que está faltando.

A sua configuração com POSTGRES_USER=postgres está correta. Ele deve ser o superusuário principal. Não mude nada aqui.

Foi criado um arquivo ./db_dump/01-create-user.sh. O prefixo 01- é importante para garantir que ele seja executado
antes do seu arquivo alfresco-db.sql (já que os scripts são executados em ordem alfabética). Ele executa o comando
CREATE ROLE alfresco LOGIN PASSWORD 'alfresco'; usando as variáveis de ambiente do contêiner para se conectar.

Torne o Script Executável:

```bash
chmod +x ./db_dump/01-create-user.sh
```

## Credenciais

Crie o arquivo com a senha:

```bash
mkdir secrets
# Evite que os comandos fiquem no histórico do shell, desabilitando o histórico
set +o history
# Use echo -n para garantir que nenhum caractere de nova linha seja adicionado ao final da senha, o que poderia causar falhas de autenticação.
echo -n 'sua-senha-longa' > ./secrets/postgres_password.txt
echo -n 'sua-senha-longa' > ./secrets/alfresco_admin_password.txt
# Reabilite o histórico do shell
set -o history

# Opcional, mas recomendado:
# Torne a pasta secrets acessível apenas para o root, por segurança:
sudo chown -R root:root ./secrets/
# Define as permissões para que APENAS o dono (root) possa ler os ficheiros
# Ninguém mais, nem mesmo outros utilizadores no mesmo grupo, pode ver o conteúdo.
## obs: alguns serviços não são executados como root (p.e. www-data), assim 0600 tornaria os secrets inacessíveis
sudo chmod 600 ./secrets/*.txt
```

Adicione a pasta secrets ao .gitignore

```bash
# .gitignore
/secrets/
```

# Inicie os containers

```bash
docker compose up -d
# ou se precisa fazer o build para atualizar alguma coisa:
docker compose up -d --build
```

# Teste se base de dados funciona

```bash
docker exec -it alfresco2017_postgres bash
psql -U postgres -d alfresco
```

```sql
\dt *.*
```

# Debug

Para fazer debug no processo de build do Dockerfile:

```bash
docker compose build --progress=plain
# Ou executa o build com saída de texto e salva tudo (stdout e stderr) no arquivo build.log
docker compose build --progress=plain > build.log 2>&1
```

docker exec alfresco2017_community tail -f /opt/alfresco-community/tomcat/logs/catalina.out

/opt/alfresco-community/tomcat/conf/Catalina/localhost/share.xml

Deployment of configuration descriptor /opt/alfresco-community/tomcat/conf/Catalina/localhost/share.xml

docker exec -it alfresco2017_community vi /opt/alfresco-community/tomcat/logs/catalina.out
docker exec -it alfresco2017_community vi /opt/alfresco-community/tomcat/conf/Catalina/localhost/share.xml
