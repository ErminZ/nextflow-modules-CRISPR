VERSION=`cat VERSION`
$(aws ecr get-login --no-include-email --region us-east-1)
docker build -t 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:$VERSION .
docker push 280139460563.dkr.ecr.us-east-1.amazonaws.com/nanopore_basecalling:$VERSION

