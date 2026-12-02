using Microsoft.AspNetCore.Identity;

namespace GamerInventory.Web.Services;

public interface IPasswordService
{
    string HashPassword(string plainPassword);
    (bool IsValid, bool NeedsRehash) VerifyPassword(string storedHash, string plainPassword);
}

public class PasswordService : IPasswordService
{
    private readonly PasswordHasher<string> _hasher = new();

    public string HashPassword(string plainPassword)
    {
        return _hasher.HashPassword("GamerInventoryUser", plainPassword);
    }

    public (bool IsValid, bool NeedsRehash) VerifyPassword(string storedHash, string plainPassword)
    {
        if (string.IsNullOrWhiteSpace(storedHash) || string.IsNullOrEmpty(plainPassword))
            return (false, false);

        // Compatibilidad con usuarios semilla iniciales (SEED_Admin123!, etc.)
        if (storedHash.StartsWith("SEED_", StringComparison.Ordinal))
        {
            var expected = "SEED_" + plainPassword;
            var match = string.Equals(storedHash, expected, StringComparison.Ordinal);
            return (match, match);
        }

        var result = _hasher.VerifyHashedPassword("GamerInventoryUser", storedHash, plainPassword);
        return result switch
        {
            PasswordVerificationResult.Success => (true, false),
            PasswordVerificationResult.SuccessRehashNeeded => (true, true),
            _ => (false, false)
        };
    }
}
