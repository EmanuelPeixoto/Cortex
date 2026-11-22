{ config, ... }:
{
  services.nginx.virtualHosts.${config.services.nextcloud.hostName} = {
    serverName = config.services.nextcloud.hostName;
    quic = true;
    reuseport = true;
    listen = [
      {
        addr = "0.0.0.0";
        port = 443;
        ssl = true;
      }
      {
        addr = "[::]";
        port = 443;
        ssl = true;
      }
    ];

    enableACME = true;
    forceSSL = true;

    extraConfig = ''
      add_header Alt-Svc 'h3=":443"; ma=86400';
      access_log /var/log/nginx/nextcloud-access.log;
      error_log /var/log/nginx/nextcloud-error.log;
    '';
  };

  networking.firewall.allowedTCPPorts = [ 443 ];
  networking.firewall.allowedUDPPorts = [ 443 ]; # HTTP/3 (QUIC)
}
