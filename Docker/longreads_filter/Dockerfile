FROM cwpearson/opencl2.0-intel-cpu:latest
ARG DEBIAN_FRONTEND=noninteractive

ENV LANG=C.UTF-8 LC_ALL=C.UTF-8
ENV PATH /opt/conda/bin:$PATH

RUN apt-get update --fix-missing && apt-get install -y wget bzip2 ca-certificates unzip lsb-core libnuma-dev gcc g++ \
    libglib2.0-0 libxext6 libsm6 libxrender1 cpio procps awscli \
    git mercurial subversion default-jdk

RUN wget --quiet https://repo.anaconda.com/archive/Anaconda3-2021.11-Linux-x86_64.sh -O ~/anaconda.sh && \
    /bin/bash ~/anaconda.sh -b -p /opt/conda && \
    rm ~/anaconda.sh && \
    ln -s /opt/conda/etc/profile.d/conda.sh /etc/profile.d/conda.sh && \
    echo ". /opt/conda/etc/profile.d/conda.sh" >> ~/.bashrc && \
    echo "conda activate base" >> ~/.bashrc

RUN pip install natsort fastparquet boto3 pyathena pyarrow biopython ray
COPY chopper /opt/conda/bin/chopper

ENV PATH="/build:${PATH}"
CMD [ "/bin/bash" ]
