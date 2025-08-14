//+------------------------------------------------------------------+
//|                                           Schaff Trend Cycle.mq5 |
//|                              PipRider.com - Advanced Indicators |
//|                                          https://piprider.com    |
//+------------------------------------------------------------------+
#property copyright "PipRider.com - Advanced Trading Indicators"
#property link      "https://piprider.com"
#property version   "1.00"
#property description "Schaff Trend Cycle (STC) - Professional indicator by PipRider.com"
#property description "Combines MACD trend-following with Stochastic speed for faster, smoother signals"
#property description "Visit piprider.com for more premium indicators and trading strategies"

#property indicator_separate_window
#property indicator_buffers 4
#property indicator_plots   1

// Plot settings
#property indicator_label1  "STC"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDodgerBlue
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

// Horizontal lines
#property indicator_level1 25.0
#property indicator_level2 75.0
#property indicator_levelcolor clrGray
#property indicator_levelstyle STYLE_DOT

// Input parameters
input int    InpFastMA     = 23;    // Fast MA Period
input int    InpSlowMA     = 50;    // Slow MA Period  
input int    InpCycle      = 10;    // Cycle Period
input double InpD1         = 0.5;   // First %D smoothing factor
input double InpD2         = 0.5;   // Second %D smoothing factor

// Indicator buffers
double STCBuffer[];
double MACD_Buffer[];
double Stoch1_Buffer[];
double Stoch2_Buffer[];

// Global variables
int fast_ma_handle;
int slow_ma_handle;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
    // Display initialization message
    Print("Schaff Trend Cycle by PipRider.com initialized - Visit https://piprider.com for more indicators!");
    
    // Validate input parameters
    if(InpFastMA >= InpSlowMA)
    {
        Print("Error: Fast MA period must be less than Slow MA period");
        return(INIT_PARAMETERS_INCORRECT);
    }
    
    if(InpCycle < 1)
    {
        Print("Error: Cycle period must be greater than 0");
        return(INIT_PARAMETERS_INCORRECT);
    }
    
    if(InpD1 <= 0 || InpD1 > 1 || InpD2 <= 0 || InpD2 > 1)
    {
        Print("Error: Smoothing factors must be between 0 and 1");
        return(INIT_PARAMETERS_INCORRECT);
    }
    
    // Set indicator buffers (reduced from 5 to 4)
    SetIndexBuffer(0, STCBuffer, INDICATOR_DATA);
    SetIndexBuffer(1, MACD_Buffer, INDICATOR_CALCULATIONS);
    SetIndexBuffer(2, Stoch1_Buffer, INDICATOR_CALCULATIONS);
    SetIndexBuffer(3, Stoch2_Buffer, INDICATOR_CALCULATIONS);
    
    // Set plot properties
    PlotIndexSetString(0, PLOT_LABEL, "STC(" + 
                      string(InpFastMA) + "," + 
                      string(InpSlowMA) + "," + 
                      string(InpCycle) + ")");
    
    // Set indicator properties
    IndicatorSetString(INDICATOR_SHORTNAME, "STC by PipRider.com");
    IndicatorSetInteger(INDICATOR_DIGITS, 2);
    
    // Create MA handles for MACD calculation
    fast_ma_handle = iMA(_Symbol, _Period, InpFastMA, 0, MODE_EMA, PRICE_CLOSE);
    slow_ma_handle = iMA(_Symbol, _Period, InpSlowMA, 0, MODE_EMA, PRICE_CLOSE);
    
    if(fast_ma_handle == INVALID_HANDLE || slow_ma_handle == INVALID_HANDLE)
    {
        Print("Error: Failed to create MA handles");
        return(INIT_FAILED);
    }
    
    // Set empty value
    PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    
    // Set start position
    int start_pos = MathMax(InpSlowMA, InpCycle) + 10;
    PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, start_pos);
    
    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                      |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    if(fast_ma_handle != INVALID_HANDLE)
        IndicatorRelease(fast_ma_handle);
    if(slow_ma_handle != INVALID_HANDLE)
        IndicatorRelease(slow_ma_handle);
        
    Print("STC indicator by PipRider.com removed");
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
    // Check for minimum bars
    int min_bars = MathMax(InpSlowMA, InpCycle) + 10;
    if(rates_total < min_bars) return(0);
    
    // Get MA data
    double fast_ma[], slow_ma[];
    ArraySetAsSeries(fast_ma, false);
    ArraySetAsSeries(slow_ma, false);
    
    if(CopyBuffer(fast_ma_handle, 0, 0, rates_total, fast_ma) != rates_total ||
       CopyBuffer(slow_ma_handle, 0, 0, rates_total, slow_ma) != rates_total)
    {
        return(0);
    }
    
    // Determine calculation start position
    int start_pos = prev_calculated == 0 ? min_bars : prev_calculated - 1;
    
    // Main calculation loop
    for(int i = start_pos; i < rates_total; i++)
    {
        // Step 1: Calculate MACD
        MACD_Buffer[i] = fast_ma[i] - slow_ma[i];
        
        // Step 2: Calculate first Stochastic %K of MACD
        if(i >= InpCycle - 1)
        {
            // Use MQL5 built-in functions for better performance
            int high_idx = ArrayMaximum(MACD_Buffer, i - InpCycle + 1, InpCycle);
            int low_idx = ArrayMinimum(MACD_Buffer, i - InpCycle + 1, InpCycle);
            
            double macd_high = MACD_Buffer[high_idx];
            double macd_low = MACD_Buffer[low_idx];
            
            if(macd_high != macd_low)
            {
                double stoch_k = 100.0 * (MACD_Buffer[i] - macd_low) / (macd_high - macd_low);
                
                // Apply first smoothing (%D)
                if(i == InpCycle - 1)
                    Stoch1_Buffer[i] = stoch_k;
                else
                    Stoch1_Buffer[i] = Stoch1_Buffer[i-1] + InpD1 * (stoch_k - Stoch1_Buffer[i-1]);
            }
            else
            {
                Stoch1_Buffer[i] = i > 0 ? Stoch1_Buffer[i-1] : 50.0;
            }
        }
        
        // Step 3: Calculate second Stochastic %K of first %D
        if(i >= InpCycle * 2 - 2)
        {
            int high_idx = ArrayMaximum(Stoch1_Buffer, i - InpCycle + 1, InpCycle);
            int low_idx = ArrayMinimum(Stoch1_Buffer, i - InpCycle + 1, InpCycle);
            
            double stoch1_high = Stoch1_Buffer[high_idx];
            double stoch1_low = Stoch1_Buffer[low_idx];
            
            if(stoch1_high != stoch1_low)
            {
                double stoch2_k = 100.0 * (Stoch1_Buffer[i] - stoch1_low) / (stoch1_high - stoch1_low);
                
                // Apply second smoothing (%D) - This is our final STC value
                if(i == InpCycle * 2 - 2)
                    STCBuffer[i] = stoch2_k;
                else
                    STCBuffer[i] = STCBuffer[i-1] + InpD2 * (stoch2_k - STCBuffer[i-1]);
            }
            else
            {
                STCBuffer[i] = i > 0 ? STCBuffer[i-1] : 50.0;
            }
        }
    }
    
    return(rates_total);
}