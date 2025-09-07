## Config


### ECR nanopore_basecalling:v0.5 (dorado:0.7.1)
```
docker pull genomicpariscentre/dorado:0.7.1

docker run --privileged -it genomicpariscentre/dorado:0.7.1 
apt-get --allow-releaseinfo-change update
apt-get install -y awscli procps && apt-get clean -y
sudo dpkg-reconfigure tzdata # reset the geographic and time information

docker commit a778c254548f 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.5
$(aws ecr get-login --no-include-email --region us-east-1)
docker push 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.5
```

### ECR nanopore_basecalling:v0.4 (dorado:0.6.2)
```
docker pull genomicpariscentre/dorado:0.6.2

docker run --privileged -it genomicpariscentre/dorado:0.6.2 
apt-get --allow-releaseinfo-change update
apt-get install -y awscli procps && apt-get clean -y

docker commit fa55fbaafbd5 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.4
$(aws ecr get-login --no-include-email --region us-east-1)
docker push 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.4
```
```
dorado:0.6.2
CUDA Version 11.8.0
aws-cli/1.18.69 Python/3.6.9 Linux/5.3.0-1032-aws botocore/1.16.19
```
### ECR nanopore_basecalling:v0.4.1 (samtools:1.20)

```
docker pull staphb/samtools:1.20
docker run --privileged -it staphb/samtools:1.20 /bin/bash

apt-get --allow-releaseinfo-change update
apt-get install -y awscli procps && apt-get clean -y

docker commit 295800b9078e 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.4.1
$(aws ecr get-login --no-include-email --region us-east-1)
docker push 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.4.1
```

