/* 
 * PacbioSV Pipeline 
 * Using Nextfloq DSL2
 * 
 * Author: Ermin Zhao and Ruijia Wang 
 */ 
nextflow.enable.dsl=2

/* 
 * Pipeline Input Parameters Section 
 */

params.reads = "s3://vorbio-sequencing/pacbio_seq/PB1004-001/CCS/"
params.outdir = "s3://vorbio-analysis.dev/ermin_test/"
params.fastqPattern = '*.bam'

/* 
 * Pipeline Params Log Section 
 */
log.info """\
         PacbioSV Pipeline    
         ===================================
         reads                      : ${params.reads}
         outdir                     : ${params.outdir}
         reference                  : ${params.minimap2_fasta_file}
         index                      : ${params.minimap2_index_file}
         reference_pbsv             : ${params.pbsv_fasta_file}
         """
         .stripIndent()


/* 
 * Pipeline Log Header Section 
 */
include { pacbio_SV } from './PacbioSVCallingWorkFlow.nf'

workflow {
    pacbio_SV(
    Channel.fromPath(params.reads+params.fastqPattern, checkIfExists:false).filter { !it.name.contains('Undetermined')}
    .map { file ->
        tuple(file.name.toString().tokenize('.bam').get(0),file)}, 
        params.minimap2_index_file, params.minimap2_fasta_file, params.pbsv_fasta_file
    )                         
}

/* 
 * Pipeline Running Log Section
 */
workflow.onComplete {
println "##Pipeline execution summary##"
println "---------------------------"
println "##Pipeline version: $params.ModuleVersion"
println "##Completed at: $workflow.complete"
println "##Duration: ${workflow.duration}"
println "##Success: ${workflow.success ? 'OK' : 'failed' }"
println "##Exit status: ${workflow.exitStatus}"

}

