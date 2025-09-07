############################################################
# Dockerfile to build Mapping tools
############################################################

#FROM continuumio/miniconda3
FROM mambaorg/micromamba:0.13.1

# File Author / Maintainer
MAINTAINER Ruijia Wang
RUN apt-get update && apt-get install gcc g++ bowtie2 samtools libsys-hostname-long-perl procps \
  -y --no-install-recommends \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  && rm -rf /usr/share/man/* \
  && rm -rf /usr/share/doc/* \
  && conda install -c defaults -c conda-forge -c bioconda -y -n base --debug -c bioconda trimmomatic flash numpy minimap2 awscli bwa-mem2 bamtools bwa \
  && conda clean --all --yes

# install awscli
RUN apt-get --allow-releaseinfo-change update
RUN apt-get install -y awscli && apt-get clean -y

#install ms fonts
RUN echo "deb http://httpredir.debian.org/debian buster main contrib" > /etc/apt/sources.list \
  && echo "deb http://security.debian.org/ buster/updates main contrib" >> /etc/apt/sources.list \
  && echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | debconf-set-selections \
  && apt-get update \
  && apt-get install -y ttf-mscorefonts-installer \
  && apt-get clean \
  && apt-get autoremove -y \
  && apt-get update && apt-get install bedtools
  && rm -rf /var/lib/apt/lists/* \
  && rm -rf /usr/share/man/* \
  && rm -rf /usr/share/doc/* \
  && rm -rf /usr/share/zoneinfo
  
COPY picard.jar /usr/bin/picard.jar
