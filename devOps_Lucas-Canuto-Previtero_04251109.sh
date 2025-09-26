#!/bin/bash
echo "______________________________________________________"
echo "|Iniciando a criação/configuração da instância AWS...|"
echo -e "------------------------------------------------------\n\n"


echo "Configure suas credências:"
aws configure


echo -e "\nDigite seu token de acesso:"
read TOKEN_ACESSO

aws configure set aws_session_token $TOKEN_ACESSO



#--------------------------------------------------------------
ID_VPC=$(aws ec2 describe-vpcs  --query "Vpcs[*].[VpcId]"  --output text)
ID_AMI=ami-0360c520857e3138f



echo -e "\nDigite um nome para sua chave .pem:"
read NOME_CHAVE_PEM

EXTENSAO_CHAVE=".pem"

aws ec2 create-key-pair \
 --key-name $NOME_CHAVE_PEM \
 --region us-east-1 \
 --query 'KeyMaterial' \
 --output text > $NOME_CHAVE_PEM$EXTENSAO_CHAVE








echo -e "\n\nDeseja criar um novo grupo de segurança? s/n"
read resposta

if [ $resposta == 's' ];
then
	echo -e "\nDigite o nome do novo grupo de segurança (Nome_exemplo):"
	read NOME_NOVO_SG

	echo -e "\nDigite a descrição do novo grupo de segurança (Descricao_Exemplo):"
	read DESC_NOVO_SG

	
	aws ec2 create-security-group \
	--group-name $NOME_NOVO_SG \
	--vpc-id $ID_VPC \
	--description $DESC_NOVO_SG \
	--tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=$NOME_NOVO_SG}]"
	

	ID_SG=$(aws ec2 describe-security-groups \
	  	--query "SecurityGroups[?Tags[?Key=='Name' && Value=='$NOME_NOVO_SG']].GroupId" \
		--output text)

	



	echo -e "\nEsse SG permite SSH? s/n"
	read resposta
	if [ $resposta == 's' ];
	then
        	 aws ec2 authorize-security-group-ingress \
	         --group-id $ID_SG \
	         --protocol tcp \
	         --port 22 \
	         --cidr 0.0.0.0/0
	else
		echo -e "\nSSH negado."
	fi

	echo -e "\nEsse SG permite HTTP? s/n"
	read resposta

	if [ $resposta == 's' ];
	then

        	 aws ec2 authorize-security-group-ingress \
	         --group-id $ID_SG \
	         --protocol tcp \
	         --port 443 \
	         --cidr 0.0.0.0/0

	else
		echo "\nHTTP negado."
	fi


else
	echo -e "\n----------Grupos de segurança disponíveis para uso----------"
	aws ec2 describe-security-groups \
	--query "SecurityGroups[*].[GroupName,GroupId]" \
	--output table
	echo -e "\nDigite o ID de um grupo de segurança existente (lista acima):"
	read ID_SG
fi










echo -e "\n\nCRIAÇÃO DA INSTÂNCIA:"
echo "Quer mudar a sub-rede? (Default: us-east-1a - subnet-0bda0b4eae631cfad) s/n"
read resposta

if [ $resposta == 's' ];
then

	echo "----------Sub-Redes disponíveis para uso----------"
	aws ec2 describe-subnets \
	 --query "Subnets[*].[SubnetId,CidrBlock,AvailabilityZone,Tags.Name]" \
	 --output table
	echo "Digite o ID da sub-rede:"
	read ID_SUBREDE
else
	ID_SUBREDE="subnet-0bda0b4eae631cfad"
fi




echo -e "\nDigite o tipo da instância (ex: t3.small):"
read TIPO_INSTANCIA



echo -e "\nDigite o tamanho (> 8 GiB) do volume:"
read SIZE_VOLUME



echo -e "\nDigite um nome/tag para a instância:"
read TAG_INSTANCIA

if [ -z "$TAG_INSTANCIA" ];
then
  TAG_INSTANCIA="instancia-default"
fi





aws configure set cli_pager ""




ID_INSTANCIA=$(aws ec2 run-instances \
 --image-id $ID_AMI \
 --count 1 \
 --security-group-ids $ID_SG \
 --instance-type $TIPO_INSTANCIA \
 --subnet-id $ID_SUBREDE \
 --key-name $NOME_CHAVE_PEM \
 --block-device-mappings "[{\"DeviceName\":\"/dev/sda1\",\"Ebs\":{\"VolumeSize\":$SIZE_VOLUME,\"VolumeType\":\"gp3\",\"DeleteOnTermination\":true}}]" \
 --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$TAG_INSTANCIA}]" \
 --query "Instances[*].InstanceId" \
 --output text)

echo -e "\nInstância criada com sucesso. ID: $ID_INSTANCIA\n\n"


echo "Esperando a instância iniciar..."
sleep 4m


IP_PUBLICO=$(aws ec2 describe-instances --instance-ids "$ID_INSTANCIA" \
		--query "Reservations[].Instances[].PublicIpAddress" \
		--output text)


chmod 400 $NOME_CHAVE_PEM$EXTENSAO_CHAVE





ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'echo -e "\n\n----------CONFIGURANDO AMBIENTE SFW----------\n\n"'
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'sudo apt update && sudo apt upgrade -y'
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'sudo apt install nodejs'
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'sudo apt install mysql-server -y'
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'sudo apt install npm'



ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'echo -e "\n\nInstalações completas."'
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO "echo -e "\nVersão do Node:"
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'node --version'

ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO "echo -e "\nVersão do MySQL:"
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'mysql --version'

ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO "echo -e "\nVersão do NPM:"
ssh -i $NOME_CHAVE_PEM$EXTENSAO_CHAVE ubuntu@$IP_PUBLICO 'npm --version)'



echo -e "\n\nAcessando a instância..."
sleep 3



echo -e "\n\n ----------Instância configurada. Encerrando o  programa...----------"

exit
