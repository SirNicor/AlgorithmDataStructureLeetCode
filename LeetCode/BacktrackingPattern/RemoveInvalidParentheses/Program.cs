public static class Programm
{
    public static void Main()
    {
        
    }
    
    public static IList<string> RemoveInvalidParentheses(string s)
    {
        int open = 0, close = 0, currentLeft = 0, currentRight = 0;
        for (int i = 0; i < s.Length; i++)
        {
            if (s[i] == '(')
            {
                open++;
            }
            else
            {
                close++;
            }

            if (close > open)
            {
                currentLeft++;
            }
        }

        open = 0;
        close = 0;
        for (int i = s.Length - 1; i >= 0; i--)
        {
            if (s[i] == ')')
            {
                close++;
            }
            else
            {
                open++;
            }

            if (open > close)
            {
                currentRight++;
            }
        }
        
    }

    public static void RemoveInvalid(string s, int currentRight, int currentLeft, )
    {
        if (currentDepth == depth)
        {
            return;
        }
        else if()
    }
}