docker pull genomicpariscentre/guppy-gpu:latest
docker run --privileged --gpus all -it genomicpariscentre/guppy-gpu:latest /bin/bash
apt-get update && apt-get install unzip
exit
docker ps -a | head
docker commit a38d0a9f1bfc 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.1
$(aws ecr get-login --no-include-email --region us-east-1)
docker push 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:v0.1
