/*
 * Module File of Mapping Processes
 *
 * Institution: Vor Biopharma
 * Department: Computational Biology
 *
 */


/*
 * Mapping genome editing combined sequencing reads (SE) using minimap2
 *  ### Input must be Channel.fromPath() ### 
 */
 
process MINIMAP2_SE {
    
    tag "Mapping genome editing combined sequencing reads (SE) using minimap2 on $sample_id"
    label 'Mapping'
	
    publishDir path: "${params.outdir}/${params.ModuleVersion}/MINIMAP2_SE/${sample_id}", 
               pattern: '[!.command.]*', overwrite: true, mode: 'copy'
    publishDir path: "${params.outdir}/${params.ModuleVersion}/COMMANDS",
               pattern: ".command.*", overwrite: true, 
               saveAs: {"${sample_id}.MINIMAP2_SE.${file(it).getExtension()}"},
               mode: 'copy'

	input:
	tuple val(sample_id), path(fastq_files)
    path(minimap2_index_file)
    path(minimap2_fasta_file)
    val(minimap2_parameters)

	output:
	tuple val(sample_id), path("*.bam") , emit: MINIMAP2_SE_BAM
    path("*.bai") , emit: MINIMAP2_SE_BAI
    path("*.bam") , emit: MINIMAP2_SE_ALLBAM
	path("*.bedgrpah")
	path(".command.*")


    """
	ncpus=\$(nproc)
	ncpus="\$((\$ncpus-1))"
	minimap2 -t \$ncpus ${minimap2_parameters} ${minimap2_index_file} ${fastq_files} |samtools sort - > ${sample_id}.bam
    samtools index ${sample_id}.bam
	bedtools genomecov -ibam ${sample_id}.bam -bg > ${sample_id}.bedgrpah
    """
}

process MINIMAP2_HC {

	tag 'Align trimmed reads using minimap2 for HC data on ${pair_id}'
    label 'MappingHC'
    
	publishDir path: "${params.outdir}/${params.ModuleVersion}/MINIMAP2_HC/${pair_id}", overwrite: true, mode: 'copy'

	input:
	tuple val(pair_id), path(trimmed_reads), path(cut_txt)
    path(minimap2_index)
    path(minimap2_fasta_file)

	output:
	tuple val(pair_id), path("*_Cut_0_minimap2_n_sorted.bam"), path(cut_txt) , emit: MINIMAP2_HC_BAM


    """
    minimap2 \
    	-ax sr \
    	-k 10 \
    	-N 1 \
    	-p 0.99 \
    	-t 16 \
    	--MD \
    	-no-end-flt \
    	$minimap2_index ${trimmed_reads[0]} ${trimmed_reads[1]} | samtools sort -n - > ${pair_id}_Cut_0_minimap2_n_sorted.bam
     
    """
}


/*
 * Mapping genome editing combined sequencing reads (PE) using minimap2
 *  ### Input must be Channel.fromFilePairs() ### 
 */

process MINIMAP2_PE {
    
	tag "Mapping genome editing combined sequencing reads (SE) using minimap2 on $sample_id"
	label 'Mapping'
	
	publishDir path: "${params.outdir}/${params.ModuleVersion}/MINIMAP2_SE/${sample_id}", 
            pattern: '[!.command.]*', overwrite: true, mode: 'copy'
    publishDir path: "${params.outdir}/${params.ModuleVersion}/COMMANDS",
            pattern: ".command.*", overwrite: true, 
            saveAs: {"${sample_id}.MINIMAP2_SE.${file(it).getExtension()}"},
            mode: 'copy'
	input:
	tuple val(sample_id), path(fastq_files)
    path(minimap2_index_file)
    path(minimap2_fasta_file)
    val(minimap2_parameters)

	output:
	tuple val(sample_id), path("*.bam") , emit: MINIMAP2_SE_BAM
    path("*.bai") , emit: MINIMAP2_SE_BAI
	path(".command.*")


    """
	ncpus=\$(nproc)
	ncpus="\$((\$ncpus-1))"
	minimap2 -t \$ncpus ${minimap2_parameters} ${minimap2_index_file} ${fastq_files} |samtools sort - > ${sample_id}.bam
    samtools index ${sample_id}.bam
    """
}


process ISAAC4_PE {
    
	tag "Mapping PE reads using ISAAC4 on $sample_id"
	label 'MappingWGS'
	
	publishDir path: "${params.outdir}/${params.ModuleVersion}/ISSAAC4_PE/${sample_id}", 
            pattern: '[!.command.]*', overwrite: true, mode: 'copy'
    publishDir path: "${params.outdir}/${params.ModuleVersion}/COMMANDS",
            pattern: ".command.*", overwrite: true, 
            saveAs: {"${sample_id}.ISSAAC4_PE.${file(it).getExtension()}"},
            mode: 'copy'
	input:
	tuple val(sample_id), path(fastq_files)
    path(issaac4_fasta_file)


	output:
	path(".command.*")
	tuple val(sample_id), path("*.bam") , emit: ISAAC4_PE_BAM


    """
    ncpus=\$(nproc)
    ncpus="\$((\$ncpus-2))"
	mkdir ${sample_id}
	mv ${fastq_files[0]} ${sample_id}/lane1_read1.fastq.gz  
	mv ${fastq_files[1]} ${sample_id}/lane1_read2.fastq.gz
	isaac-align -r ${issaac4_fasta_file} -b ${sample_id}/ -f fastq-gz --base-quality-cutoff 15 --default-adapters Standard --realign-gaps no --memory-control warning -m120 --jobs \$ncpus --variable-read-length yes -o ${sample_id}
	mv ${sample_id}/Projects/default/default/sorted.bam ${sample_id}.bam
    """
}

process MINIMAP2_NANOPORE {

	tag "Align long reads using minimap2 for nanopore data on ${sample_id}"
        label 'MappingNANO'
    
	publishDir path: "${params.outdir}/${params.ModuleVersion}/MINIMAP2_NANOPORE/${sample_id}", overwrite: true, mode: 'copy'

	input:
	tuple val(sample_id), path(fastq)
        path(minimap2_index)
        path(minimap2_fasta_file)
        val(amplicon)

	output:
	tuple val(sample_id), path("*_sorted.bam"), emit: MINIMAP2_NANOPORE_RAW_BAM
	tuple val(sample_id), path("*_F2308.bam"), emit: MINIMAP2_NANOPORE_CLEANNED_BAM
	path("*_F230.bam")
	path("*.bedgraph")
	path("*.bai"), emit: MINIMAP2_NANOPORE_BAI
	path("*.txt")
	
    """
    minimap2 -t 22 --MD -a ${minimap2_fasta_file} ${fastq} -o ${sample_id}.bam
    samtools sort ${sample_id}.bam -o ${sample_id}_sorted.bam
    samtools index ${sample_id}_sorted.bam
    samtools stats ${sample_id}_sorted.bam | grep ^SN | cat > ${sample_id}_sorted.txt
    samtools view -F 2308 ${sample_id}_sorted.bam -o ${sample_id}_F2308.bam
    samtools index ${sample_id}_F2308.bam
    samtools view -F 230 ${sample_id}_sorted.bam -o ${sample_id}_F230.bam
    samtools index ${sample_id}_F230.bam
    bedtools genomecov -ibam ${sample_id}_sorted.bam -bg > ${sample_id}.bedgraph
    bedtools genomecov -ibam ${sample_id}_F2308.bam -bg > ${sample_id}_F2308.bedgraph
    samtools view -bh ${sample_id}_F2308.bam ${amplicon} -o ${sample_id}_${amplicon}_F2308.bam
    samtools stats ${sample_id}_${amplicon}_F2308.bam | grep ^SN | cat > ${sample_id}_${amplicon}_F2308.txt
    samtools sort ${sample_id}_${amplicon}_F2308.bam -o ${sample_id}_${amplicon}_sorted.bam
    samtools index ${sample_id}_${amplicon}_sorted.bam    
    """
}

    process PBMM2_PACBIO {

        tag 'Align long reads using pbmm2 for pacbio data on $sample_id'
        label 'MappingPacbio'

        publishDir path: "${params.outdir}/${params.ModuleVersion}/PBMM2_PACBIO/${sample_id}", overwrite: true, mode: 'copy'

        input:
        tuple val(sample_id), path(bam_read)
        path(minimap2_index)
        path(minimap2_fasta_file)

        output:
        tuple val(sample_id), path("*_h38.bam"), emit: PBMM2_PACBIO_RAW_BAM
        tuple val(sample_id), path("*_F2308.bam"), emit: PBMM2_PACBIO_CLEANNED_BAM
        path("*.bedgraph")
        path("*.bai"), emit: PBMM2_PACBIO_BAI
        path("*.txt")

    """ 
    pbmm2 align ${minimap2_index} ${bam_read} ${sample_id}_h38.bam --sort --preset CCS --sample {sample_id} --log-level INFO --log-level DEBUG   
    samtools stats ${sample_id}_h38.bam | grep ^SN | cat > ${sample_id}_sorted.txt
    samtools view -F 2308 ${sample_id}_h38.bam -o ${sample_id}_F2308.bam
    samtools index ${sample_id}_F2308.bam
    bedtools genomecov -ibam ${sample_id}_h38.bam -bg > ${sample_id}.bedgraph
    bedtools genomecov -ibam ${sample_id}_F2308.bam -bg > ${sample_id}_F2308.bedgraph
    """
}

/*
 * Sort aligned .bam file
  *  ### Input must be Channel.fromPath(BAMFILE) ### 
 */


process SORT_ALIGNED_BAM {

    tag "Sort aligned bam file - $sample_id"
    memory = { 30.GB * task.attempt }

    publishDir path: "${params.outdir}/sorted_bam/${sample_id}", 
               pattern: '*.bam*', 
               overwrite: true, 
               mode: 'copy'

    publishDir path: "${params.outdir}/COMMANDS",
               pattern: ".command.*", overwrite: true, 
               saveAs: {"${sample_id}.SORT_ALIGNED_BAM.${file(it).getExtension()}"},
               mode: 'copy'

    input:
    tuple val(sample_id), path(bam_file)

    output:
    tuple val(sample_id), path("*.bam") , emit: sorted_bam_file
    path(".command.*")

    script:
    bam_base_name = bam_file.toString().tokenize(".").dropRight(1).join(".")

    """

    ncpus=\$(nproc)
    ncpus="\$((\$ncpus-1))"
    sorted_bam_file=${bam_base_name}.sortedByCoord.bam
    samtools sort -@ \$ncpus -O bam -o \$sorted_bam_file $bam_file
    samtools index -@ \$ncpus \$sorted_bam_file \${sorted_bam_file}.bai

    """

}


/*
 * Mapping WGS reads (PE or SE) using BWAMEM
 *  ### Input must be Channel.fromFilePairs() ### 
 */

process BWAMEM_MEM {

	tag "Mapping genome editing combined sequencing reads using bwa on $sample_id"
	label 'Mapping'
    echo true

	publishDir path: "${params.outdir}/${params.ModuleVersion}/BWAMEM_MEM/${sample_id}", 
            pattern: '[!.command.]*', overwrite: true, mode: 'copy'

    input:
	tuple val(sample_id), path(fastq_files)
    path(bwa2_index_dir)
    val(bwa2_index)
    val(platform)
    output:
    tuple val(sample_id), path("*.bam") , emit: sorted_bam_file

    script:

    """
    ncpus=\$(nproc)
    ncpus="\$((\$ncpus-1))"
    bwa mem -t \$ncpus ${bwa2_index} ${fastq_files} | samtools sort -@ \$ncpus -o ${sample_id}.raw.bam -
    java -jar /usr/bin/picard.jar AddOrReplaceReadGroups I=${sample_id}.raw.bam O=${sample_id}.sorted.bam RGID=${sample_id} RGLB=lib1 RGPL=${platform} RGPU=unit1 RGSM=${sample_id}
    rm ${sample_id}.raw.bam
    """
}


