# Tamamen uydurma veri
R=/srv/nas
for i in $(seq 1 40); do
  sudo -u staff1 sh -c "head -c 200000 /dev/urandom > $R/shared/photo-$i.bin"
done
for m in 01 02 03; do
  sudo -u acct1 sh -c "{ echo 'invoice,amount'; seq -f 'INV-%04g,100' 1 200; } > $R/accounting/invoices-2026-$m.csv"
done
sudo -u manager1 sh -c "echo 'Sample plan' > $R/management/plan.txt"
du -sh $R/shared $R/accounting $R/management
