process pbsv{

  publishDir path: "${params.outdir}/${params.ModuleVersion}/pbsv", overwrite: true, mode: 'copy'

  label 'pbsv'

  tag "Run pbsv on ${sample_id}"

  input:
  tuple val(sample_id), path(bam)
  tuple val(sample_id), path(bam)
  path(pbsv_fasta_file)
  path(baifiles)
  
  output:
  path("*.vcf")

  """
  pbsv discover ${sample_id}_h38.bam ${sample_id}_h38.svsig.gz --min-svsig-length 10 --min-ref-span 300 --max-skip-split 100 --downsample-max-alignments 0 -q 15
  pbsv call ${pbsv_fasta_file} ${sample_id}_h38.svsig.gz ${sample_id}_pbsv.vcf -j 16 --chunk-length "1M" --min-sv-length 50 --min-realign-length 300 --types "DEL,INS,INV,DUP,BND,CNV" --cluster-max-length-perc-diff 0 --cluster-max-ref-pos-diff 0 --cluster-min-basepair-perc-id 10 -B 1 -A 1 -O 1 -S 0 -P 0.0001 --max-consensus-coverage 100000
  pbsv call ${pbsv_fasta_file} ${sample_id}_h38.svsig.gz ${sample_id}_pbsv_10bp.vcf -j 16 --chunk-length "1M" --min-sv-length 10 --min-realign-length 300 --types "DEL,INS,INV,DUP,BND,CNV" --cluster-max-length-perc-diff 0 --cluster-max-ref-pos-diff 0 --cluster-min-basepair-perc-id 10 -B 1 -A 1 -O 1 -S 0 -P 0.0001 --max-consensus-coverage 100000
  pbsv discover ${sample_id}_F2308.bam ${sample_id}_h38_F2308.svsig.gz --min-svsig-length 10 --min-ref-span 300 --max-skip-split 100 --downsample-max-alignments 0 -q 15
  pbsv call ${pbsv_fasta_file} ${sample_id}_h38_F2308.svsig.gz ${sample_id}_F2308_pbsv.vcf -j 16 --chunk-length "1M" --min-sv-length 50 --min-realign-length 300 --types "DEL,INS,INV,DUP,BND,CNV" --cluster-max-length-perc-diff 0 --cluster-max-ref-pos-diff 0 --cluster-min-basepair-perc-id 10 -B 1 -A 1 -O 1 -S 0 -P 0.0001 --max-consensus-coverage 100000
  pbsv call ${pbsv_fasta_file} ${sample_id}_h38_F2308.svsig.gz ${sample_id}_pbsv_F2308_10bp.vcf -j 16 --chunk-length "1M" --min-sv-length 10 --min-realign-length 300 --types "DEL,INS,INV,DUP,BND,CNV" --cluster-max-length-perc-diff 0 --cluster-max-ref-pos-diff 0 --cluster-min-basepair-perc-id 10 -B 1 -A 1 -O 1 -S 0 -P 0.0001 --max-consensus-coverage 100000

  """
}
