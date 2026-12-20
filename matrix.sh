textutil -convert docx fixture.txt
textutil -convert rtf fixture.txt
cupsfilter fixture.txt > fixture.pdf
for a in Safari 'Google Chrome'; do
 for f in html pdf txt; do bash check.sh "$a" fixture.$f; done
done
for f in txt docx rtf; do bash check.sh TextEdit fixture.$f; done
bash check.sh Preview fixture.pdf
bash check.sh 'Visual Studio Code' fixture.txt
bash check.sh 'Pages Creator Studio' fixture.docx
