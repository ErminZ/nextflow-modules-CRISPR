############################################################
### Dockerfile for known SV blastn ###
############################################################

# based on
FROM ncbi/blast:2.15.0
# File Author / Maintainer and institution
LABEL maintainer="Ermin Zhao"
LABEL description="Known SV Blastn"

ENV DEBIAN_FRONTEND=noninteractive

# install dependencies
RUN apt-get update && apt-get install -y \
    awscli \
    python3-pip \
    git \
    gcc \
    g++ \
    zlib1g-dev \
    make \
    libz-dev \
    libxml2 \
    libbz2-dev \
    liblzma-dev \
    gzip \
    && rm -rf /var/lib/apt/lists/*

# Download and install third party tools
WORKDIR /blast
RUN wget https://github.com/samtools/htslib/releases/download/1.17/htslib-1.17.tar.bz2 \
    && tar -xvjf htslib-1.17.tar.bz2 \
    && cd htslib-1.17 \
    && ./configure \
    && make \
    && make install \
    && cd .. \
    && rm -rf htslib-1.17 htslib-1.17.tar.bz2 \
    && apt-get clean
    
# Install Python packages
RUN pip3 install --no-cache-dir pandas
 
RUN wget https://github.com/shenwei356/seqkit/releases/download/v2.4.0/seqkit_linux_amd64.tar.gz  && \
    tar -zxf seqkit_linux_amd64.tar.gz

RUN wget https://github.com/lh3/seqtk/archive/refs/tags/v1.4.tar.gz && \
    tar -xzvf v1.4.tar.gz && \
    cd seqtk-1.4 && \
    make && \
    cp seqtk  ../ && \
    cd ..

## 
ENV PATH=$PATH:/blast/

# Reset the DEBIAN_FRONTEND to dialog after the install
ENV DEBIAN_FRONTEND=dialog
