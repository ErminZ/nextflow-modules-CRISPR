############################################################
# Dockerfile to build clair3 SNP caller tool
############################################################

#FROM clair3 docker image
FROM hkubal/clair3:v1.0.8

# File Author / Maintainer
MAINTAINER Ermin Zhao

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install gcc g++ bowtie2 samtools libsys-hostname-long-perl procps \
  -y --no-install-recommends \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  && rm -rf /usr/share/man/* \
  && rm -rf /usr/share/doc/* \
  && conda install -c defaults -c conda-forge -c bioconda -y -n base --debug -c bioconda gatk4 msisensor-pro tabix ascat cancerit-allelecount \
  && conda clean --all --yes

# install awscli
RUN apt-get --allow-releaseinfo-change update
RUN apt-get install -y awscli texlive texlive-latex-extra texlive-latex-recommended bcftools && apt-get clean -y
RUN pip install matplotlib

# Reset the DEBIAN_FRONTEND to dialog after the install
ENV DEBIAN_FRONTEND=dialog
