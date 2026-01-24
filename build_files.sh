# build_files.sh
# pip install -r requirements.txt (Vercel installs automatically)
python3 manage.py collectstatic --noinput
