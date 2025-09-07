process guppy{

  publishDir path: "${params.outdir}/${runid}/${params.ModuleVersion}/guppy", overwrite: true, mode: 'copy'

  label 'guppy'

  tag "${runid}"

 

  input:
  path(pod5_directory)
  val(runid)
  val(sampleid)

  output:
  path "*.fastq.gz"

 

  script:
  """
  mkdir -p ${runid}/guppy_output
  guppy_basecaller -i ${pod5_directory} -s ${runid}/guppy_output -c dna_r10.4.1_e8.2_400bps_sup.cfg -x "cuda:all:100%" --trim_adapters
  cat ${runid}/guppy_output/pass/*.fastq > ${sampleid}_R1_001.fastq
  gzip ${sampleid}_R1_001.fastq
  """
}

process dorado{
  publishDir path: "${params.outdir}/${runid}/${params.ModuleVersion}/doradoV7", overwrite: true, mode: 'copy'
  label 'dorado_v7'
  tag "${params.runid}"
  input:
  path(pod5_directory) 
  val(sample_id)
  val(runid)

  output:
  tuple val(sample_id), path("*.bam"), emit: dorado_NANOPORE_RAW_BAM
  tuple val(sample_id), path("*_summary.tsv")
  script:
  """
  dorado duplex sup ${pod5_directory} > ${sample_id}.bam --min-qscore 10
  dorado summary ${sample_id}.bam > ${sample_id}_dorado_summary.tsv  
  """
}
process samtoolsFASTQ {

  tag "Corvert raw BAM data to FASTQ on $runid"
  label 'samtoolsFASTQ'
    
  publishDir path: "${params.outdir}/${params.runid}/${params.ModuleVersion}/dorado", overwrite: true, mode: 'copy'

  input:
  tuple val(sample_id), path(bam)
  val(runid)
  output:
  tuple val(sample_id), path("*.bam"), emit: samtools_NANOPORE_BAM
  tuple val(sample_id), path("*.fastq.gz"), emit: samtools_NANOPORE_fastq


  """  
  samtools view -b -d dx:1 ${sample_id}.bam > ${sample_id}_duplex.bam
  samtools view -b -d dx:0 ${sample_id}.bam > ${sample_id}_simplex_Unpaired.bam
  samtools view -b -d dx:-1 ${sample_id}.bam > ${sample_id}_simplex_paired.bam
  samtools fastq -T "*" ${sample_id}_duplex.bam | gzip > ${sample_id}_duplex_R1_001.fastq.gz
  samtools fastq -T "*" ${sample_id}_simplex_Unpaired.bam | gzip > ${sample_id}_simplex_Unpaired_R1_001.fastq.gz  
  samtools fastq -T "*" ${sample_id}_simplex_paired.bam | gzip > ${sample_id}_simplex_paired_R1_001.fastq.gz  
  """
}
process sniffles2{

  publishDir path: "${params.outdir}/${params.ModuleVersion}/sniffles2/${sample_id}", overwrite: true, mode: 'copy'

  label 'sniffles2'

  tag "Run sniffles2 on ${sample_id}"

  input:
  tuple val(sample_id), path(bamfiles)
  path(minimap2_fasta_file)
  path(baifiles)
  
  output:
  path("*.vcf")

  """
  sniffles --threads 22 --minsupport 100 --minsvlen 10 --no-qc --long-ins-length 8000 --cluster-merge-len 0.01 --reference ${minimap2_fasta_file} --input ${sample_id}_F2308.bam -v ${sample_id}_F2308_noQC.vcf
  sniffles --threads 22 --minsupport 100 --minsvlen 10 --no-qc --output-rnames --long-ins-length 8000 --cluster-merge-len 0.01 --reference ${minimap2_fasta_file} --input ${sample_id}_F2308.bam -v ${sample_id}_F2308_noQC_name.vcf

  """
}

process blastn {

    tag "Known SV quatification using BLASTN"
    label 'blastn_sv'
    publishDir path: "${params.outdir}/${params.ModuleVersion}/NanoporeSVQuant/blastn/${sample_id}", overwrite: true, mode: 'copy'
 
    input:
    tuple val(sample_id), path(input_file)
    path(blastdb)

    output:
    path('*.txt')
    path('*.fq.gz')
    tuple val(sample_id), path('*_NHEJ_WT_others_R1_001.fq.gz'), emit: blastn_NANOPORE_minimap2_FASTQ
    path('*.csv')

    """
    seqtk seq -a ${input_file} > ${sample_id}.fa
    makeblastdb -in ${blastdb} -dbtype nucl
    blastn -query ${sample_id}.fa -db ${blastdb} -outfmt "6 qseqid sseqid pident length mismatch gapopen qstart qend qlen sstart send sstrand sstrand evalue bitscore" -evalue 0.01 -perc_identity 95 -out ${sample_id}_${blastdb}.txt 
    calculate_depth_CAR.py -input_file ${sample_id}_${blastdb}.txt -output_readID_others readsID_NHEJ_WT_others.txt -output_readID_CAR readsID_CAR.txt -output_readID_backbone readsID_Backbone.txt -output_sum ${sample_id}_${blastdb}_summary.csv
    seqtk subseq ${input_file} readsID_NHEJ_WT_others.txt | bgzip > ${sample_id}_NHEJ_WT_others_R1_001.fq.gz
    seqtk subseq ${input_file} readsID_CAR.txt | bgzip > ${sample_id}_CAR_R1_001.fq.gz
    seqtk subseq ${input_file} readsID_Backbone.txt | bgzip > ${sample_id}_Backbone_R1_001.fq.gz
    """
}

process fastcat {
    tag "Trim reads by length"
    label "wf_common"
    publishDir path: "${params.outdir}/${params.ModuleVersion}/NanoporeSVQuant/fastcat/${sample_id}", overwrite: true, mode: 'copy'

    input:
    tuple val(sample_id), path(input_file)
    
    output:
    tuple val(sample_id), path("*_fastcat.fq.gz"), emit: fastcat_NANOPORE_TRIM_FASTQ
    path('*.tsv')
    path('*.tsv.gz')    
    
    """
    fastcat -b 3800 -a 1200 -s ${sample_id} -r per-read-stats.tsv.gz -f per-file-stats.tsv ${input_file} | bgzip > ${sample_id}_fastcat.fq.gz
    """
}

process clair3{

  publishDir path: "${params.outdir}/${params.ModuleVersion}/NanoporeSVQuant/clair3/${sample_id}", overwrite: true, mode: 'copy'

  label 'clair3'

  tag "clair3 on ${sample_id}"

  input:
  tuple val(sample_id), path(bam)
  path(minimap2_fasta_file)
  path(minimap2_index)
  path(baifiles)  

  output:
  path( "*")

  script:
  """
  /opt/bin/run_clair3.sh --threads=100 --ref_fn=${minimap2_fasta_file} --bam_fn=${sample_id}_h38_F2308.bam --platform="ont" --model_path="/opt/models/guppy5" --output=${sample_id}_clair3/ --var_pct_full=1 --var_pct_phasing=1 --include_all_ctgs --enable_long_indel --min_coverage=1000 --snp_min_af=0.1 --indel_min_af=0.2
  """
}
