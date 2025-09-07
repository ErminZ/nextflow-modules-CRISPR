process call_paftools {
    label "singlecell"
    cpus 1
    input:
        path "ref_genes.gtf"
    output:
        path "ref_genes.bed", emit: ref_genes_bed
    """
    paftools.js gff2bed -j ref_genes.gtf > ref_genes.bed
    """
}

process get_chrom_sizes{
    label "singlecell"
    cpus 1
    input:
        path "ref_genome.fai"
    output:
        path 'chr_sizes', emit: ref_chrom_sizes
    """
    cut -f1,2 ref_genome.fai | sort -V > chr_sizes
    """
}

process build_minimap_index{
    /*
    Build minimap index from reference genome
    */
    label "singlecell"
    cpus params.resources_mm2_max_threads
    memory '16 GB'
    input:
        path "reference.fa"
    output:
        path "genome_index.mmi", emit: index
    script:
    """
    minimap2 -t ${task.cpus} -I 16G -d "genome_index.mmi" "reference.fa"
    """
}

process align_to_ref {
    label "singlecell"
    cpus params.resources_mm2_max_threads
    input:
        tuple val(meta),
              val(chunk_id),
              path("reads.fastq")
        path "genome_index.mmi"
        path "ref_genes.bed"
        path "ref_chrom_sizes.tsv"
    output:
        tuple val(meta),
              path("${meta.alias}_sorted.bam"), 
              path("${meta.alias}_sorted.bam.bai"), 
              emit: bam_sort
        tuple val(meta),
              val(chunk_id),
              path("bam_info.tsv"),
              emit: bam_info
    """
     minimap2 -ax splice -uf --secondary=no --MD -t $task.cpus \
      --junc-bed ref_genes.bed $params.resources_mm2_flags  \
      genome_index.mmi reads.fastq \
        | samtools view -b --no-PG -t ref_chrom_sizes - \
        | tee >(samtools sort -@ 2 --no-PG  - > "${meta.alias}_sorted.bam") \
        | seqkit bam -F - 2> bam_info.tsv

    samtools index -@ ${task.cpus} "${meta.alias}_sorted.bam"
    """
}


// workflow module
workflow align {
    take:
        stranded_fq
        ref_genome
        ref_genome_idx
        ref_genes_gtf
    main:
        call_paftools(ref_genes_gtf)
        get_chrom_sizes(ref_genome_idx)
        build_minimap_index(ref_genome)
        align_to_ref(
            stranded_fq,
            build_minimap_index.out.index,
            call_paftools.out.ref_genes_bed,
            get_chrom_sizes.out.ref_chrom_sizes)
    emit:
        bam_sort = align_to_ref.out.bam_sort
        bam_info = align_to_ref.out.bam_info
}
import java.util.ArrayList;

process get_contigs {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path('sample.bam'),
              path('sample.bam.bai')

    output:
        tuple path("${meta.alias}_contigs"),
            val(meta),
            emit: contigs
    """
    samtools idxstats sample.bam \
        | gawk '/^[^*]/{print\$1}' \
        | gawk NF > "${meta.alias}_contigs"
    """
}

process generate_whitelist{
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("barcodes/?_barcode.tsv")
        path("barcode_longlist_dir")
    output:
        tuple val(meta),
              path("*whitelist.tsv"), 
              emit: whitelist
        tuple val(meta),
              path("*kneeplot.png"), 
              emit: kneeplot
        tuple val(meta),
              path("${meta.alias}.uncorrected_bc_counts.tsv"), 
              emit: uncorrected_bc_counts
    """
    workflow-glue knee_plot \
        --barcodes_dir barcodes/ \
        --long_list "barcode_longlist_dir/${meta['bc_long_list']}" \
        --exp_cells ${meta['expected_cells']} \
        --output_whitelist "${meta.alias}.whitelist.tsv" \
        --output_plot "${meta.alias}.kneeplot.png" \
        --output_uncorrected_barcodes "${meta.alias}.uncorrected_bc_counts.tsv"
    """
}

process assign_barcodes{
    label "singlecell"
    cpus 1
    memory 1.5.GB
    input:
         tuple val(meta),
               path("whitelist.tsv"),
               path("extract_barcodes.tsv")
    output:
        tuple val(meta),
              path("bc_assign_counts.tsv"),
              emit: chrom_assigned_barcode_counts
        tuple val(meta),
              path("extract_barcodes_with_bc.tsv"),
              emit: tags
    """
    workflow-glue assign_barcodes \
        --output_tags extract_barcodes_with_bc.tsv \
        --output_counts bc_assign_counts.tsv \
        --max_ed $params.barcode_max_ed \
        --min_ed_diff $params.barcode_min_ed_diff \
        --extract_barcode_tags extract_barcodes.tsv \
        --chunksize $params.process_chunk_size \
        --whitelist whitelist.tsv
    """
}

process split_gtf_by_chroms {
    label "singlecell"
    cpus 1
    input:
        path("ref.gtf")
    output:
        path("*"), emit: chrom_gtf
    """
    gawk '/^[^#]/ {print>\$1".gtf"}' ref.gtf 
    """
}   

process cluster_umis {
    label "singlecell"
    cpus 1
    // Benchmarking showed that memory usage was ~ 15x the size of read_tags input.
    // Set a minimum memory requirement of 1.0GB to allow for overhead.
    memory {1.0.GB.toBytes()  + (read_tags.size() * 20) }
    input:
        tuple val(meta),
              val(chr),
              path("chrom_feature_assigns.tsv"),
              path(read_tags, stageAs: "read_tags.tsv")
    output:
        tuple val(meta),
              val(chr),
              path("${meta.alias}_${chr}.read_tags.tsv"),
              emit: read_tags  // For BAM tagging
        tuple val(meta),
              path("${meta.alias}_${chr}.final_tags.tsv"),
              emit: final_read_tags  // For user output
    """
    workflow-glue cluster_umis \
        --chrom ${chr} \
        --feature_assigns chrom_feature_assigns.tsv \
        --read_tags read_tags.tsv \
        --output_read_tags "${meta.alias}_${chr}.read_tags.tsv" \
        --workflow_output "${meta.alias}_${chr}.final_tags.tsv"
    """
}

process tag_bams {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("align.bam"),
              path("align.bam.bai"),
              val(chr),
              path('tags.tsv')
    output:
         tuple val(meta),
              path("${meta.alias}.${chr}.tagged.bam"),
              path("${meta.alias}.${chr}.tagged.bam.bai"),
              emit: tagged_bam
    script:
    """
    workflow-glue tag_bam \
        --in_bam align.bam \
        --tags tags.tsv \
        --out_bam ${meta.alias}.${chr}.tagged.bam \
        --chrom ${chr}

    samtools index ${meta.alias}.${chr}.tagged.bam
    """
}

process combine_tag_files {
    // A file named 'read_tags' is a required output.
    // collectFile's 'name' argument does not work when being applied to
    // a channel that returns tuples. It groups and names according to the
    // first element of the tuple. Hence this process.
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("tags*.tsv")
    output:
        tuple val(meta),
              path("${meta.alias}_read_tags.tsv")
    """
    awk 'FNR>1 || NR==1' *.tsv > "${meta.alias}_read_tags.tsv"
    """
}

process combine_final_tag_files {
    // Combine the final
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("tags*.tsv")
    output:
        tuple val(meta),
              path("${meta.alias}.read_tags.tsv")
    """
    awk 'FNR>1 || NR==1' *.tsv > "${meta.alias}.read_tags.tsv"
    """
}


process combine_bams_and_tags {
    // Merge all BAM and tags files chunks
    label "wf_common"
    cpus Math.min(8, params.max_threads)
    memory "8 GB"
    input:
        tuple val(meta),
              path('bams/*aln.bam'),
              path('bams/*.aln.bam.bai'),
              path('tags/*tags.tsv')
    output:
        tuple val(meta),
              path("*tagged.sorted.bam"), 
              path("*tagged.sorted.bam.bai"),
              emit: merged_bam
        tuple val(meta),
              path("chr_tags/*"),
              emit: merged_tags
    """
    samtools merge -@ ${task.cpus -1} --write-index -o "${meta.alias}.tagged.sorted.bam##idx##${meta.alias}.tagged.sorted.bam.bai" bams/*.bam

    mkdir chr_tags
    # merge the tags TSVs, keep header from first
    csvtk concat -tT tags/* \
        | csvtk split -tl -f chr -o chr_tags/
    # Strip appended source filename ("stdin-"") from the split TSVs
    for file in chr_tags/*; do mv "\${file}" "\${file//stdin-//}"; done
    """
}

process combine_chrom_bams {
    // Merge all chromosome bams by sample_id
    label "wf_common"
    cpus Math.min(8, params.max_threads)
    memory "8 GB"
    input:
        tuple val(meta),
              path(chrom_bams),
              path('chrom.bam.bai')
    output:
        tuple val(meta),
              path("*tagged.sorted.bam"),
              path("*tagged.sorted.bam.bai"),
              emit: bam_fully_tagged
    """
    samtools merge -@ ${task.cpus - 1} --write-index -o "${meta.alias}.tagged.sorted.bam##idx##${meta.alias}.tagged.sorted.bam.bai" ${chrom_bams};
    """
}


process stringtie {
    label "singlecell"
    cpus Math.max(params.max_threads / 4, 4.0)
    // Memory usage for this process is usually less than 3GB, but some cases it may go over this.
    memory = { 3.GB * task.attempt }
    maxRetries = 3
    errorStrategy = { task.exitStatus in 137..140 ? 'retry' : 'terminate' }
    input:
        path 'ref_genome.fa'
        path 'ref_genome.fa.fai'
        tuple val(meta),
              path("align.bam"),
              path("align.bam.bai"),
              val(chr),
              path("chr.gtf")

    output:
        tuple val(meta),
              val(chr),
              path("${meta.alias}.transcriptome.fa"),
              path("chr.gtf"),
              path("${meta.alias}.stringtie.gff"),
              path("reads.fastq"),
              emit: read_tr_map
    script:
    """
    # Add chromosome label (-l) to generated transcripts
    # so we don't get name collisions during file merge later
    samtools view -h align.bam ${chr}  \
         | tee >(stringtie -L ${params.stringtie_opts} -p ${task.cpus} -G chr.gtf -l "${chr}.stringtie" \
             -o "${meta.alias}.stringtie.gff" - ) \
         | samtools fastq > reads.fastq
    # Get transcriptome sequence
    gffread -g ref_genome.fa -w "${meta.alias}.transcriptome.fa" "${meta.alias}.stringtie.gff"
    """
}


process align_to_transcriptome {
    label "singlecell"
    cpus Math.max(params.max_threads / 10, 4.0)
    // The average memory required for this step is usually ~ 4-5GB. However peak RSS scales with reference size but
    // not all that predicatably. So until a better memory heuristic is found, employ a error strategy where
    // the default 5GB is increased by 5GB upon each error, up to a maximum value of 25GB
    memory = { 5.GB  * task.attempt }
    maxRetries = 5
    errorStrategy = { task.exitStatus in 137..140 ? 'retry' : 'terminate' }
    input:
        tuple val(meta),
              val(chr),
              path('transcriptome.fa'),
              path('chr.gtf'),
              path('stringtie.gff'),
              path("reads.fq")
    output:
        tuple val(meta),
              val(chr),
              path("chr.gtf"),
              path("tr_align.bam"),
              path('stringtie.gff'),
              emit: read_tr_map
    script:
    // Provide at least 2 cores to mm2
    def mm2_threads = Math.max(task.cpus - 3, 2)
    // Remove the mm2 + samtools view cores and give the rest to sorting
    def st_threads = Math.max(task.cpus - 1 - mm2_threads, 1)
    """
    minimap2 -ax map-ont \
        --end-bonus 10 \
        -p 0.9 \
        -N 3 \
        -t $mm2_threads \
        transcriptome.fa \
        reads.fq \
        | samtools view -h -@ 1 -b -F 2052 - \
        | samtools sort -n -@ $st_threads --no-PG - > tr_align.bam
    """
}


process assign_features {
    label "singlecell"
    // Benchmarking showed that memory usage scales with tags file size.
    memory { 1.0.GB.toBytes() + (tags.size() * 2 ) }
    cpus 1
    input:
        tuple val(meta),
              val(chr),
              path("chr.gtf"),
              path("tr_align.bam"),
              path('stringtie.gff'),
              path(tags, stageAs: 'tags.tsv')
    output:
        tuple val(meta),
              val(chr),
              path("${meta.alias}.${chr}.feature_assigns.tsv"),
              emit: feature_assigns
        tuple val(meta),
              path("gffcompare.annotated.gtf"),
              emit: annotation
    """
    # gffcomapre maps transcript reference IDs to query transcripts.
    gffcompare -o gffcompare -r chr.gtf stringtie.gff

    workflow-glue assign_features \
        --transcriptome_bam tr_align.bam \
        --gffcompare_tmap gffcompare.stringtie.gff.tmap \
        --gtf chr.gtf \
        --tags tags.tsv \
        --chunksize $params.process_chunk_size \
        --output "${meta.alias}.${chr}.feature_assigns.tsv" \
        --min_mapq ${params.gene_assigns_minqv}
    """
}

process umi_gene_saturation {
    label "singlecell"
    cpus 4
    input:
        tuple val(meta),
              path("read_tags.tsv")
    output:
        tuple val(meta),
              path("*saturation_curves.png"),
              emit: saturation_curve
    """
    export POLARS_MAX_THREADS=$task.cpus

    workflow-glue calc_saturation \
        --output "${meta.alias}.saturation_curves.png" \
        --read_tags read_tags.tsv
    """
}

process construct_expression_matrix {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("read_tags.tsv")
    output:
        tuple val(meta),
              path("*gene_expression.counts.tsv"),
              path("*transcript_expression.counts.tsv"),
              emit: matrix_counts_tsv
    """
    workflow-glue gene_expression \
        --output_prefix "${meta.alias}" \
        --read_tags read_tags.tsv
    """
}

process process_expression_matrix {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("gene_matrix_counts.tsv"),
              path("transcript_matrix_counts.tsv")
    output:
        tuple val(meta),
              val('gene'),
              path("${meta.alias}.gene_expression.processed.tsv"),
              emit: gene_matrix_processed_tsv
        tuple val(meta),
              val('transcript'),
              path("${meta.alias}.transcript_expression.processed.tsv"),
              emit: transcript_matrix_processed_tsv
        tuple val(meta),
              path("${meta.alias}.gene_expression.mito.tsv"),
              emit: mito_expression_tsv
    """
    workflow-glue process_matrix \
        --min_genes $params.matrix_min_genes \
        --min_cells $params.matrix_min_cells \
        --max_mito $params.matrix_max_mito \
        --mito_prefix ${params.mito_prefix} \
        --norm_count $params.matrix_norm_count \
        --gene_counts gene_matrix_counts.tsv \
        --sample_id ${meta.alias} \
        --transcript_counts transcript_matrix_counts.tsv
    """
}


process umap_reduce_expression_matrix {
    label "singlecell"
    cpus 1
    // Most runs will use less than 10GB memory, but large numbers of cells (above 15K)
    // nan lead to memory usage over 20GB. Max here is 32GB 
    memory { 8.GB * task.attempt }
    maxRetries 4
    errorStrategy {task.exitStatus in [137,140] ? 'retry' : 'terminate'}
    input:
        tuple val(repeat_num),
              val(meta),
              val(data_type),
              path(matrix)
    output:
        tuple val(meta),
                path("${data_type}_umap_${repeat_num}.tsv"),
                emit: matrix_umap_tsv
    """
    workflow-glue umap_reduce \
        --output ${data_type}_umap_${repeat_num}.tsv \
        ${matrix}
    """
}

process merge_transcriptome {
    // Merge the annotated GFFs and transcriptome sequence files
    label "singlecell"
    cpus 1
    memory "2GB"
    input:
        tuple val(meta),
            path('fasta/?.fa'),
            path('gffs/?.gff')
    output:
        tuple val(meta),
            path("${meta.alias}.transcriptome.gff.gz"),
            path("${meta.alias}.transcriptome.fa.gz"),
            emit: merged_annotation
    """
    # Concatenate transcriptome files, remove comments (from gff) and compress
    find fasta/ -name '*.fa' -exec cat {} + | gzip > "${meta.alias}.transcriptome.fa.gz"
    find gffs/ -name '*.gff' -exec cat {} + |grep -v '^#' | gzip > "${meta.alias}.transcriptome.gff.gz"
    """
}


process pack_images {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta),
              path("images_${meta.alias}/*")
    output:
         tuple val(meta),
              path("images_${meta.alias}")
    """
    echo packing images
    """
}


workflow process_bams {
    take:
        bam
        extracted_barcodes
        gtf
        bc_longlist_dir
        ref_genome_fasta
        ref_genome_idx
    main:
        chr_gtf = split_gtf_by_chroms(gtf)
            .flatten()
            .map {file -> 
                // create [chr, gtf]
                tuple(file.baseName, file)}

        get_contigs(bam)

        contigs = get_contigs.out.contigs
            .splitCsv().map{it -> [it[0][0], it[1]]}

        // Keep only the contigs that are referenced in the gtf
        contigs = chr_gtf
            .cross(contigs) // -> [[ chr, chr.gtf], [chr, meta]]
            // [meta, chr, chr.gtf]
            .map {chr_gtf, chr_meta -> [chr_meta[1], chr_meta[0], chr_gtf[1]]}

        generate_whitelist(
            extracted_barcodes.groupTuple(),
            bc_longlist_dir)

        assign_barcodes(
             generate_whitelist.out.whitelist
            .cross(extracted_barcodes)
            .map {it ->
                    meta = it[0][0]
                    whitelist = it[0][1]
                    barcodes = it[1][1]
                    [meta, whitelist, barcodes]
                })

        // Combine the BAM and tags chunks
        combine_bams_and_tags(
            bam.groupTuple()
                .join(assign_barcodes.out.tags.groupTuple()))

        // Split the tags by chromosome
        chr_tags = combine_bams_and_tags.out.merged_tags
            .transpose()
            .map {meta, file -> [meta, file.baseName, file]}

        stringtie(
            ref_genome_fasta,
            ref_genome_idx,
            combine_bams_and_tags.out.merged_bam
                .combine(chr_gtf))

        align_to_transcriptome(stringtie.out.read_tr_map)

        assign_features(
            align_to_transcriptome.out.read_tr_map
            .join(chr_tags, by: [0, 1]))

        cluster_umis(
            assign_features.out.feature_assigns
            // Join on [sample meta,chr]
            .join(chr_tags, by: [0, 1]))

        tag_bams(bam
             // cross by sample_id on the output of cluster_umis to return
             // [sample_id, chr, kit_name, bam, bai, tags.tsv]
            .cross(cluster_umis.out.read_tags)
            .map {it -> it.flatten()[0, 1, 2, 4, 5 ]})

        read_tags = combine_tag_files(
            cluster_umis.out.read_tags
             .map {it -> it[0, 2]}.groupTuple())

       final_read_tags = combine_final_tag_files(
            cluster_umis.out.final_read_tags.groupTuple())

        umi_gene_saturation(read_tags)

        construct_expression_matrix(read_tags)

        process_expression_matrix(
            construct_expression_matrix.out.matrix_counts_tsv)

        if (params.plot_umaps == true) {
            umap_reduce_expression_matrix(
                Channel.from(1..params.umap_n_repeats)
                .combine(
                    process_expression_matrix.out.gene_matrix_processed_tsv
                    .concat(
                        process_expression_matrix.out.transcript_matrix_processed_tsv)))
             umaps = umap_reduce_expression_matrix.out.matrix_umap_tsv.groupTuple()
        }else{
            umaps = process_expression_matrix.out.gene_matrix_processed_tsv
                // Make optinal file for each sample - [sample_id, OPTIONAL_FILE]
                .map {[it[0], file("$projectDir/data/OPTIONAL_FILE")]}
        }

        if (params.merge_bam) {
            combine_chrom_bams(tag_bams.out.tagged_bam
                .groupTuple())
            // [sample_id, bam]
            tagged_bams = combine_chrom_bams.out.bam_fully_tagged
        }else{
            tagged_bams = tag_bams.out.tagged_bam
            // [sample_id, bam, bai]
            .map {it -> it[0, 1, 2]}
            .groupTuple()
        }

    pack_images(
        generate_whitelist.out.kneeplot
       .concat(umi_gene_saturation.out.saturation_curve)
       .groupTuple())

    merge_transcriptome(
        assign_features.out.annotation.groupTuple()
            .join(stringtie.out.read_tr_map.groupTuple())
            .map{
                meta, ann_tr_gff, chr, tr_fa, ref_gtf, str_gff, fastq  ->
                [meta, tr_fa, ann_tr_gff]})

    // Tidy up channels prior to output
    proc_expresion_out = process_expression_matrix.out.gene_matrix_processed_tsv
        .concat(process_expression_matrix.out.transcript_matrix_processed_tsv)
        .map {it -> it[0, 2]}.groupTuple()

    emit:
        results = umaps
            .join(umi_gene_saturation.out.saturation_curve)
            .join(final_read_tags)
            .join(construct_expression_matrix.out)
            .join(proc_expresion_out)
            .join(process_expression_matrix.out.mito_expression_tsv)
            .join(generate_whitelist.out.whitelist)
            .join(generate_whitelist.out.uncorrected_bc_counts)
            .join(generate_whitelist.out.kneeplot)
            .join(tagged_bams)
            .join(pack_images.out)
            .join(merge_transcriptome.out)
            .map{it -> it.flatten()}

        // Emit sperately for use in the report
        final_read_tags = final_read_tags
        plots = pack_images.out.collect{it -> it[1]}.collect()
        white_list = generate_whitelist.out.whitelist
        gene_expression = process_expression_matrix.out.gene_matrix_processed_tsv.map {it -> it[0, 2]}
        transcript_expression = process_expression_matrix.out.transcript_matrix_processed_tsv.map {it -> it[0, 2]}
        mitochondrial_expression = process_expression_matrix.out.mito_expression_tsv
        umap_matrices = umaps
}
process call_adapter_scan {
    label "singlecell"
    cpus 2
    // Benchmarking has shown that memory usage is ~ 1.5x times fastq size.
    // Smaller chunks sizes have a larger ratios, so 1G is added to account for this.
    // Occasionally memory requirements are higher so attempt retries with increasing memory too.
    memory { 1.0.GB.toBytes() + (chunk.size() * 2) * task.attempt}
    maxRetries = 3
    errorStrategy = { task.exitStatus in 137..140 ? 'retry' : 'terminate' }
    input:
        tuple val(meta),
              val(chunk_id),
              path(chunk, stageAs: 'chunk.fq.gz')
    output:
        tuple val(meta), val(chunk_id), path("${meta.alias}_adapt_scan.fastq.gz"), emit: stranded_fq_chunked
        tuple val(meta), path("${meta.alias}_adapt_scan.tsv"), emit: read_config_chunked
    script:
    def fl = params.full_length_only ? "--keep_fl_only": ""
    """
    export POLARS_MAX_THREADS=$task.cpus

    workflow-glue adapter_scan_vsearch \
    chunk.fq.gz \
    --kit ${meta['kit_name']} \
    --output_fastq "${meta.alias}_adapt_scan.fastq.gz" \
    --output_tsv  "${meta.alias}_adapt_scan.tsv" \
    ${fl}
    """
}


process combine_adapter_tables {
    label "singlecell"
    cpus 1
    input:
        tuple val(meta), path("adapters.tsv")
    output:
        tuple val(meta), path("${meta.alias}_read_config.tsv"), emit: read_config
    """
    # Concatenate tsv file keeping header from first file.
    awk 'FNR==1 && NR!=1{next;}{print}' adapters.tsv* > "${meta.alias}_read_config.tsv"
    """
}


process summarize_adapter_table {
    label "singlecell"
    cpus 1
    memory 1.5.GB
    input:
        tuple val(meta), path(read_config)
    output:
        tuple val(meta), path("${meta.alias}.config_stats.json"), emit: config_stats
    """
    workflow-glue summarise_adapters \
        --read_config_tsv "${read_config}" \
        --sample_id "${meta.alias}" \
        --out "${meta.alias}.config_stats.json" \
        --threads $task.cpus
    """
}

process extract_barcodes{
    label "singlecell"
    cpus 2
    memory "2.0 GB"
    input:
        tuple val(meta),
              val(chunk_id),
              path("fastq_chunk.fq")
        path "bc_longlist_dir"

    output:
        tuple val(meta),
              val(chunk_id),
              path("bc_extract_${chunk_id}.tsv"),
              emit: extracted_bc_umi
        tuple val(meta),
              path("high_quality_bc_counts.tsv"),
              emit: barcode_counts
        tuple val(meta),
            val(chunk_id),
            path("stranded_trimmed_${chunk_id}.fastq"),
            emit: trimmed_fq

    """
    workflow-glue extract_barcode \
        fastq_chunk.fq \
        bc_longlist_dir/${meta['bc_long_list']} \
        -t ${task.cpus} \
        --kit ${meta["kit_name"]} \
        --adapter1_suff_length $params.barcode_adapter1_suff_length \
        --min_barcode_qv $params.barcode_min_quality \
        --barcode_length ${meta['barcode_length']} \
        --umi_length ${meta['umi_length']} \
        --output_read_tags "bc_extract_${chunk_id}.tsv" \
        --output_barcode_counts "high_quality_bc_counts.tsv" \
        --output_trimmed_fastq "stranded_trimmed_${chunk_id}.fastq"
    """
}


// workflow module
workflow stranding {
    take:
        read_chunks
        bc_longlist_dir
    main:
         // Rejig checks to so each is  [meta, fastq_chunk]
        meta_chunks = read_chunks.flatMap({it ->
            if (it[1].getClass() != java.util.ArrayList){
                // If only one path, `it` will be [sample_id, path]
                return [it]
            }
            l = [];
            for (x in it[1]){
                l.add(tuple(it[0], x))
            }
            return l
        })
        call_adapter_scan(meta_chunks)
        combine_adapter_tables(call_adapter_scan.out.read_config_chunked.groupTuple())
        summarize_adapter_table(combine_adapter_tables.out.read_config)
        extract_barcodes(
            call_adapter_scan.out.stranded_fq_chunked,
            bc_longlist_dir)

    emit:
        stranded_trimmed_fq = extract_barcodes.out.trimmed_fq
        extracted_barcodes = extract_barcodes.out.extracted_bc_umi
        high_qual_bc_counts = extract_barcodes.out.barcode_counts
        config_stats = summarize_adapter_table.out.config_stats
}
