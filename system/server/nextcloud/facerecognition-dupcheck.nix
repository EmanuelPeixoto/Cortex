{ config, pkgs, ... }:
let
  dupCheck = pkgs.writeShellScript "nextcloud-facerecognition-dupcheck" ''
    set -euo pipefail
    psql="${config.services.postgresql.package}/bin/psql"

    # Duplicate faces: same photo (file) + same position, with 2+ records.
    dup_faces="$($psql -h /run/postgresql -d nextcloud -tAc "SELECT COUNT(*) FROM (SELECT f.id, ROW_NUMBER() OVER (PARTITION BY i.file, f.x, f.y, f.width, f.height ORDER BY f.id ASC) AS rn FROM oc_facerecog_faces f JOIN oc_facerecog_images i ON f.image = i.id) t WHERE rn > 1;")"

    # Duplicate persons: same name (case-insensitive) for the root user.
    dup_persons="$($psql -h /run/postgresql -d nextcloud -tAc "SELECT COUNT(*) FROM (SELECT 1 FROM oc_facerecog_persons p WHERE p.\"user\" = 'root' GROUP BY lower(p.name) HAVING COUNT(*) > 1) t;")"

    if [ "$dup_faces" != "0" ] || [ "$dup_persons" != "0" ]; then
      echo "facerecognition-dupcheck: $dup_faces rostos duplicados | $dup_persons pessoas duplicadas" \
        | ${config.systemd.package}/bin/systemd-cat -t facerecognition-dupcheck -p warning
    fi
  '';
in
{
  systemd.services.nextcloud-face-dupcheck = {
    description = "Nextcloud Face Recognition – duplicate check";
    after = [ "postgresql.service" ];
    requires = [ "postgresql.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = dupCheck;
      User = "nextcloud";
      Group = "nextcloud";
    };
  };

  systemd.timers.nextcloud-face-dupcheck = {
    wantedBy = [ "timers.target" ];
    unitConfig.Description = "Nextcloud Face Recognition – duplicate check (daily)";
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };
}
