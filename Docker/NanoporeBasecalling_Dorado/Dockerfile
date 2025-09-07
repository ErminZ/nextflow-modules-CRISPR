############################################################
# Dockerfile to build Nanopore Basecalling Dorado V0.7
############################################################

FROM mgenomicpariscentre/dorado:0.7.1

# File Author / Maintainer
MAINTAINER Ermin Zhao

# install awscli
RUN apt-get --allow-releaseinfo-change update
RUN apt-get install -y awscli texlive texlive-latex-extra texlive-latex-recommended bcftools && apt-get clean -y

