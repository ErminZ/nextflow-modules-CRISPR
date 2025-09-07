#!/usr/bin/env nextflow

nextflow.enable.dsl=2
/*
 * Known SV quatification using Blastn 
 *
 * Author: Ermin Zhao
 */

/*
 * Pipeline input parameters, if using new dataset and/or database make sure to update
 */

params.reads = "s3://vorbio-sequencing/minion01/20240920_1341_MN43115_FAZ36134_91188FAF/2.8.1/dorado/"
params.outdir = "s3://vorbio-analysis/nanopore/240920-88FAF-00770/"
params.blastdb = "s3://vorbio-bioinformatics/efs/reference/CARinserted_amplicon_HDR/On-targetCAR_5amplicon_3amplicon_CARinserted_backbone.fa"
params.fastqPattern = "*_R1_001.fastq.gz"
params.amplicon = "chr14:22546938-22548522"
/*
 * Brief pipeline description and parameters
 */
log.info """\
         Nanopore SV Quantification Pipeline    
         ===================================        
         reads                 : ${params.reads}
         outdir                : ${params.outdir}
         blastdb               : ${params.blastdb}
         amplicon              : ${params.amplicon}
         reference             : ${params.minimap2_fasta_file}
         index                 : ${params.minimap2_index_file}
         """
         .stripIndent()

include { blastn_sv } from './NanoporeSVQuantWorkFlow.nf'

/*
 * Execute workflow
 */


// Execution
workflow {
    blastn_sv(
    Channel.fromPath(params.reads+params.fastqPattern, checkIfExists:false).filter { !it.name.contains('Undetermined')}
    .map { file ->
        tuple(file.name.toString().replace('_R1_001.fastq.gz',''),file)}.view(), params.blastdb, params.minimap2_index_file, params.minimap2_fasta_file,params.amplicon)
}


/*
 * Pipeline Running Log and Summary Section
 */
workflow.onComplete {
println "------------------------------"
println "##Pipeline execution summary##"
println "##Pipeline version: $params.ModuleVersion"
println "##Completed at: ${workflow.complete}"
println "##Duration: ${workflow.duration}"
println "##Success: ${workflow.success ? 'OK' : 'failed' }"
println "##Exit status: ${workflow.exitStatus}"
}
