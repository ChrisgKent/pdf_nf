#!/usr/bin/env nextflow
nextflow.enable.dsl=2


log.info """\
    P R I M E R - D I M E R - F I N D E R    
    =====================================
    """
    .stripIndent()


process read_bedfile {
    label "process_single"
    container "biocontainers/primalbedtools:1.0.0--pyhdfd78af_0"

    input:
    path(bedfile_path)

    output:
     stdout

    script:
    """
    #!/usr/local/bin/python

    from primalbedtools.scheme import Scheme

    s = Scheme.from_file("$bedfile_path")

    for bl in s.bedlines:
        print(bl.primername, bl.sequence, sep=",")
    """ 
}

process find_primer_site {
    label "process_single"
    container "biocontainers/seqkit:2.10.1--he881be0_0"
    errorStrategy 'terminate'

    input:
    path read_fasta
    tuple val(primer_name), val(primer_seq)

    output:
    tuple val(primer_name), path("${primer_name}.bed")

    script:
        """
        cat $read_fasta | seqkit locate -p $primer_seq -m 1 --bed > ${primer_name}.bed
        """
}

process find_primer_ds {
    label "process_low"
    container "biocontainers/seqkit:2.10.1--he881be0_0"
    errorStrategy 'terminate'

    input:
    path read_fasta
    tuple val(primer_name), path(primer_bed)

    output:
    tuple val(primer_name),path("${primer_name}.ds.fasta")

    script:
        """
        cat ${read_fasta} | seqkit subseq --bed ${primer_bed} -f -d ${params.primer_ds_size} | seqkit seq -m ${params.primer_min_ds_size} > ${primer_name}.ds.fasta
        """
}

process count_primer_ds {
    label "process_single"
    container "biocontainers/seqkit:2.10.1--he881be0_0"
    errorStrategy 'terminate'
    publishDir "${params.outdir}/", mode: 'copy', overwrite: true

    input:
    tuple val(primer_name), path(ds_fasta)

    output:
     path("${primer_name}.ds.count")

    script:
        """
        cat ${ds_fasta} | seqkit seq -s | sort | uniq -c | sort -r > ${primer_name}.ds.count
        """
}

proce









workflow {
    read_fasta_ch = channel.value(file(params.read_fasta))
    primers_ch = read_bedfile(params.bedfile_path).splitCsv()

    
    found_primers_sites_ch = find_primer_site(read_fasta_ch, primers_ch)
    found_primer_ds_ch = find_primer_ds(read_fasta_ch, found_primers_sites_ch)
    count_primer_ds_ch = count_primer_ds(found_primer_ds_ch)

}