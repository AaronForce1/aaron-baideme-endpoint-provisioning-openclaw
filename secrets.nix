# https://github.com/ryantm/agenix
# Update secrets with agenix cli. When you save that file its content will be encrypted with all the public keys mentioned in the secrets.nix file.
#  ```
#  agenix -e cells/homemanager/secrets/ssh-config.age -i ~/.ssh/id_ed25519_homemanager
#  ```
let
  aaronbaideme = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC9OjtA4Fyca/WomJTOMswFtGt9gMoDDJMPm9AtihKXV5tyr21SkCiL3MSkLIlEVtsQcMgXRzWOH3Kp8gShzy5dykefbtIhAaVVdAR+ofd0y1U7UsPEarAe/kWWLPttcFExQCOeERzFlp7witJYqWDW/Nt/PyFz+ie5lJHT4/1upiG/z8vrhpeVV09n3HM/+9LMMY0mCgSYqq/OKkHVEJVhV/vLhqX2LvAX3DpzX17H4N4rvYHxeYf0wqVoPL27MLHUyX+1DTfI6hi4O0SFKzlrUo1SZZGmT/62jgIm/THHjjwY98j4twYUYo+O59yZT385A10MawMi4wnIgfY1/mAfW+V6/ExEOiwgPNAwAvmKVpxSjAd7RDrYwzRznaTpcFL04w9lhqazfrqNeZ0f6+uQhEF/9sjQ1ZlieVEJCTo2T3taCjt2/kf4bvUvahFdZYdDOg6CB0gtM3nK1GgajFFcurh2hSafH1OAxeVhvrl+2MHKfo3SJsg1khQ1S8hZG7GwZqw72ozMmvbwj8ZGQGE1L3HJoyf60FtH+NvZxibMYTy2bi64/9BIQ6SzeF79w1+WahHL+jmeE5zkr+SdjKaBnGu0h80r0SKIvApqtXp5kDKWYBVGPDWxIr87pajwNxJ09y3gwWovtkbj6XQN8FpOCxZ6r5CQNlVrvQ2DcGmgeQ== cardno:29 644 637";
  workuser = "ssh-ed25519 xxx";
  users = [aaronbaideme];
in {
  "cells/homemanager/secrets/ssh-config.age".publicKeys = users;
  "cells/homemanager/secrets/nix.conf.age".publicKeys = users;
  "cells/homemanager/secrets/sops-age-key.age".publicKeys = users;
}