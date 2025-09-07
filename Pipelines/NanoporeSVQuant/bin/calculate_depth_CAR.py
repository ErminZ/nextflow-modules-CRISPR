#!/usr/bin/env python3

import argparse
import pandas as pd

# Parse command-line arguments
parser = argparse.ArgumentParser(description="Calculate depth and classify read IDs.")
parser.add_argument("-input_file", required=True, help="Input BLASTN file")
parser.add_argument("-output_readID_others", required=True, help="Output file for NHEJ/WT/Other read IDs")
parser.add_argument("-output_readID_CAR", required=True, help="Output file for CAR inserted read IDs")
parser.add_argument("-output_readID_backbone", required=True, help="Output file for Backbone read IDs")
parser.add_argument("-output_sum", required=True, help="Output summary CSV file")
args = parser.parse_args()

# Assign arguments to variables
input_file = args.input_file
output_readID_others = args.output_readID_others
output_readID_CAR = args.output_readID_CAR
output_readID_backbone = args.output_readID_backbone
output_sum = args.output_sum

# Define column names for the BLASTN file
col_names = [
            'qseqid', 'ref', 'pident', 'length', 'mismatch', 'ngap',
                'qstart', 'qend', 'qlen', 'sstart', 'send', 'sstrand', 'evalue', 'bitscore'
                ]
df = pd.read_csv(input_file, sep='\t', names=col_names)

# Total unique reads
reads_total = df['qseqid'].nunique()

# Exclude reads that match the "Backbone" reference
backbone_readsID = df[df['ref'] == 'Backbone']['qseqid'].unique()
backbone_number = len(backbone_readsID)
df_NoBackbone = df[~df['qseqid'].isin(backbone_readsID)]

# Reads containing high-quality amplicons: ontarget5 and ontarget3
ontarget5 = df_NoBackbone[df_NoBackbone['ref'] == 'ontarget5']
ontarget5 = ontarget5[ontarget5['length'] > 544]
ontarget5_readsID = ontarget5['qseqid'].unique()
ontarget5_number = len(ontarget5_readsID)

ontarget3 = df_NoBackbone[df_NoBackbone['ref'] == 'ontarget3']
ontarget3 = ontarget3[ontarget3['length'] > 921]
ontarget3_readsID = ontarget3['qseqid'].unique()
ontarget3_number = len(ontarget3_readsID)

# Overlap of ontarget5 and ontarget3 read IDs
ontarget_readID = set(ontarget5_readsID) & set(ontarget3_readsID)
ontarget_number = len(ontarget_readID)

# Reads containing CAR insertions
CAR_ontarget = df_NoBackbone[df_NoBackbone['ref'] == 'CARamplicon']
CAR_ontarget = CAR_ontarget[CAR_ontarget['length'] > 3149]
CAR_ontarget_readsID = CAR_ontarget['qseqid'].unique()
CAR_ontarget_number = len(CAR_ontarget_readsID)

# Generate NHEJ/WT/Other reads (ontarget reads without CAR insertion)
readsID_NHEJ_WT_others = set(ontarget_readID) - set(CAR_ontarget_readsID)

# Write the NHEJ/WT/Other read IDs to the output file
with open(output_readID_others, 'w') as f:
        for read_id in readsID_NHEJ_WT_others:
                    f.write(f"{read_id}\n")

with open(output_readID_CAR, 'w') as f:
        for read_id in CAR_ontarget_readsID:
                    f.write(f"{read_id}\n")

with open(output_readID_backbone, 'w') as f:
        for read_id in backbone_readsID:
                    f.write(f"{read_id}\n")

 # Generate a summary of the results
summary_data = {
     'total_reads': [reads_total],
     'Backbone_reads_excluded': [backbone_number],
     'ontarget5_reads': [ontarget5_number],
     'ontarget3_reads': [ontarget3_number],
     'depth_amplicon': [ontarget_number],
     'CAR_inserted_reads': [CAR_ontarget_number]
     }
df_summary = pd.DataFrame(summary_data)

# Save the summary to a CSV file
df_summary.to_csv(output_sum, index=False)

