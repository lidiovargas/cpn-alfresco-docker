## Network

Antes de prosseguir, verifique se o módulo "macvlan" está carregado no kernel do seu sistema. Você pode verificar isso usando o seguinte comando:
verifique 
eq=1 ttl=64 t
```bash
lsmod | grep macvlan
```

Se não estiver carregado, você pode carregá-lo manualmente usando o seguinte comando:

```bash
sudo modprobe macvlan
```

Check the name of the network interface in the host

```bash
ifconfig
```

ou 

```bash
ip address show
```

The result from our example is `eno1`

## Crie uma rede ipvlan


# Network tutorial

Docker networking is CRAZY!! (you NEED to learn it)
https://www.youtube.com/watch?v=bKFMS5C4CG0


No roteador da CPN (Tplink Archer c7 v5.0):
- Network > Advanced Routing > +Add
- Network Destination: 10.88.1.0
- Subnet Mask 255.255.255.0
- Default Gateway: 10.88.0.98
- Interface: LAN
- Description: Docker VLAN


Rode um novo container


# SIMULAÇÕES DOM. 2023-07-23

docker network create -d ipvlan \
  --subnet=10.88.1.0/24 \
  -o parent=eno1 -o ipvlan_mode=l3 \
  ipvl3

# Ajustando rotas no host
Por especificação de segurança, o host e container não se comunicam. 
Necessário criar um link manualmente no host do docker

sudo ip link add ipvl3 link eno1 type ipvlan mode l3
sudo ip link set ipvl3 up
sudo ip addr add 10.88.0.59/24 dev ipvl3
sudo ip route add 10.88.1.0/24 dev ipvl3

sudo ip link add link eno1 name ipnet0 type ipvlan mode l3
sudo ip link set ipnet0 up
sudo ip route add 10.88.1.0/24 dev ipnet0
sudo ip address add 10.88.0.50/24 dev ipnet0

# UNDO - desfazer
sudo ip route del 10.88.1.0/24 dev ipvl3
sudo ip addr del 10.88.0.59/24 dev ipvl3
sudo ip link set ipvl3 down
sudo ip link del ipvl3

# Ajustando o Firewall do host
sudo iptables -A INPUT -i ipvl3 -j ACCEPT
sudo iptables -A FORWARD -i ipvl3 -o eno1 -j ACCEPT
sudo iptables -A FORWARD -i eno1 -o ipvl3 -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A OUTPUT -o ipvl3 -j ACCEPT
sudo iptables -A OUTPUT -o eno1 -d 10.88.0.0/24 -j ACCEPT
sudo iptables -t nat -A POSTROUTING -o eno1 -s 10.88.1.0/24 -j MASQUERADE




# Container de teste
Para criar um container com a nova rede

```bash
docker run -itd --rm --network ipvl3 --ip 10.88.1.10 --name loki busybox
```
# Testando pings:

```bash
ping 10.88.1.10 -c 3                      # from docker host
docker exec loki ping 10.88.0.98 -c 3     # from docker host

docker exec loki ping 10.88.0.119 -c 3    # to another machine in subnetI
ping 10.88.1.10                           # from another machine in subnet, not the docker host 

docker exec loki ip addr
docker exec loki ping google.com -c 3
docker exec loki ping 10.88.0.98 -c 3
```

# Persistindo roteamento
ATENÇÃO: as modificações acima desaprecem ao reiniciar o linux. 

Caso deseje persistir o roteamento, no Debian/Ubuntu:

`sudo vi /etc/network/if-up.d/ipvl3`

com o conteúdo

```bash
#!/bin/sh
ip link add ipvl3 link eno1 type ipvlan mode l3
ip link set ipvl3 up
ip addr add 10.88.0.59/24 dev ipvl3
ip route add 10.88.1.0/24 dev ipvl3
```

Dê permissão de execução ao script:

`sudo chmod +x /etc/network/if-up.d/ipvl3`

Caso deseje aplicar as alterações do arquivo sem reiniciar, execute manualmente o script de inicialização:

`sudo /etc/network/if-up.d/ipvl3`

## --------------------------------------------------------------------------
# Persistindo configurações de firewall

### Para exibir as regras atuais do iptables (tabela filter):
sudo iptables -S

### Para exibir as regras atuais do iptables (tabela nat):
sudo iptables -S -t nat


### Para persistir as alterações do iptables em arquivo (tabelas filter+nat):
sudo mkdir -p /etc/iptables/
sudo sh -c "iptables-save > /etc/iptables/rules.v4"

### Para restaurar as configurações de um arquivo no iptables:
sudo iptables-restore < /etc/iptables/rules.v4

### Para aplicar as configurações automaticamente no reinicio do OS:
sudo apt-get update
sudo apt-get install iptables-persistent

### ---------------------------------------------------------------------------


