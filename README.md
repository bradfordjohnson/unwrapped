Create `dbt/seeds/salt.csv` once (pulling from macOS Keychain or generating a random hex string):

```bash
{
  echo "salt_value"
  openssl rand -hex 32
} > dbt/seeds/salt.csv
```

Then seed and build from `dbt/`:

```bash
cd dbt
dbt seed -s salt
```