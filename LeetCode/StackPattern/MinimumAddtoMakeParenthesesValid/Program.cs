public static class Programm
{
    public static void Main()
    {
        var s = Console.ReadLine();
        Console.WriteLine(MinAddToMakeValid(s));
    }
    
    public static int MinAddToMakeValid(string s)
    {
        int result = 0, balance = 0;
        foreach (char c in s)
        {
            if (c == '(')
            {
                balance++;
            }
            else
            {
                if (balance <= 0)
                {
                    result++;
                }
                else
                {
                    balance--;
                }
            }
        }

        return result + balance;
    }
}