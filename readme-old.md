# Copy installer
cp /opt/alfresco-installers/5.2-201707/alfresco-community-installer-201707-linux-x64.bin ./

# Storage persistance (volume)

Create a volume

```bash
docker volume create alfresco-vol2
```

# Network
See ./ipvlan.md


# Rodando o alfresco, REDE IPVL3
```bash
cp /opt/restored-files/74924584/opt/alfresco-backup/alfresco-db.sql /opt/alfresco-docker/database/

docker build -t cpn/alfresco-community-201707:latest .

docker run -d \
  --name acs2 \
  --network ipvl3 --ip 192.168.1.20 \
  --mount type=bind,source=/mnt/server2-vg/opt/alfresco-community-1-live/alf_data/contentstore,target=/opt/alfresco-community/alf_data/contentstore \
  --mount type=bind,source=/mnt/server2-vg/opt/alfresco-community-1-live/alf_data/contentstore.deleted,target=/opt/alfresco-community/alf_data/contentstore.deleted \
  --mount type=bind,source=/mnt/server2-vg/opt/alfresco-community-1-live/alf_data/solr4,target=/opt/alfresco-community/alf_data/solr4 \
  --mount type=bind,source=/opt/http-proxy/certs/alfresco2.cpn.com.br/,target=/etc/letsencrypt \
  --restart=always \
  cpn/alfresco-community-201707:latest
```



# Rodando Alfresco EM PRODUÇÃO COM DOCKER, REDE HOST, (base de dados fora e manual)
docker build -t cpn/alfresco-community-201707:latest .

sudo /opt/alfresco-community/postgresql/scripts/ctl.sh start

docker container stop acs1
docker container rm acs1
docker run -d \
  --name acs1 \
  --network host \
  --mount type=bind,source=/opt/alfresco-community/alf_data/contentstore,target=/opt/alfresco-community/alf_data/contentstore \
  --mount type=bind,source=/opt/alfresco-community/alf_data/contentstore.deleted,target=/opt/alfresco-community/alf_data/contentstore.deleted \
  --mount type=bind,source=/opt/alfresco-community/alf_data/solr4,target=/opt/alfresco-community/alf_data/solr4 \
  --mount type=bind,source=/opt/http-proxy/certs-merged,target=/etc/letsencrypt \
  --restart=always \
  cpn/alfresco-community-201707:latest




# E caso precise entrar no container que acabou de criar, digite:

```bash
docker exec -it acs1 bash
```

Para desconectar (dettach) do container sem desligar ele, dentro da linha
de comando, digite a sequencia `Ctrl P` + `Ctrl Q`. Caso digite `exit`
o container será desligado.

