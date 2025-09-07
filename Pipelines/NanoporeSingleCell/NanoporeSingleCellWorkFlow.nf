include {call_adapter_scan;combine_adapter_tables;summarize_adapter_table;extract_barcodes;call_paftools;get_chrom_sizes;build_minimap_index;align_to_ref;get_contigs;generate_whitelist;assign_barcodes;split_gtf_by_chroms;cluster_umis;tag_bams;combine_tag_files;combine_final_tag_files;combine_bams_and_tags;combine_chrom_bams;stringtie;align_to_transcriptome;assign_features;umi_gene_saturation;construct_expression_matrix;process_expression_matrix;umap_reduce_expression_matrix;merge_transcriptome;pack_images} from '../../Modules/NanoporeSingleCellModules.nf'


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

