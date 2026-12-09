using AssettoServer.Server;
using AssettoServer.Server.Configuration;
using Microsoft.Extensions.Hosting;

namespace SonmezCarSwitchPlugin;

// Oyunculara kucuk bir online script gonderir. Script, Sonmez Arac Secici uygulamasindan gelen
// "su araca gec" istegini ac.reconnectTo({ carID = ... }) ile uygular (sunucuya otomatik yeniden baglanir).
// Ayrica uygulamaya sunucu adini ve trafik (AI=fixed) arac modellerini bildirir.
public class CarSwitchPlugin : IHostedService
{
    public CarSwitchPlugin(CarSwitchConfiguration pluginConfiguration,
        ACServerConfiguration configuration,
        CSPServerScriptProvider scriptProvider)
    {
        if (!configuration.Extra.EnableClientMessages)
        {
            throw new ConfigurationException("SonmezCarSwitchPlugin icin extra_cfg.yml'de EnableClientMessages: true olmali");
        }

        var hidden = Enumerable.Empty<string>();
        if (pluginConfiguration.HideTrafficModels)
        {
            // Sadece tum slotlari AI=fixed olan (trafik) modeller gizlenir; oyuncu slotu olan modeller kalir
            hidden = configuration.EntryList.Cars
                .GroupBy(c => c.Model.ToLowerInvariant())
                .Where(g => g.All(c => c.AiMode == AiMode.Fixed))
                .Select(g => g.Key);
        }

        scriptProvider.AddScript(ScriptSource.Lua, "sonmezcarswitch.lua", new Dictionary<string, object>
        {
            ["serverName"] = $"\"{Clean(configuration.Server.Name)}\"",
            ["hiddenModels"] = $"\"{Clean(string.Join(',', hidden))}\"",
        });
    }

    private static string Clean(string s) => s.Replace("\"", "").Replace("\\", "").Replace("\r", " ").Replace("\n", " ");

    public Task StartAsync(CancellationToken cancellationToken) => Task.CompletedTask;

    public Task StopAsync(CancellationToken cancellationToken) => Task.CompletedTask;
}
