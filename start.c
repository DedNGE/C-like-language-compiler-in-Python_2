double complexMath(double x, double y) {
    return sin(x) * cos(y) + pow(x, y) - sqrt(fabs(x - y));
}

int bitOperations(int num) {
    return (num << 2) | (num >> 3) ^ (num & 255) + (num | 255);
}

double financialCalculations(double principal, double rate, int years) {
    return principal * pow(1 + rate / 100.0, years) + principal * (1 + rate / 100.0 * years);
}

double temperatureConversions(double celsius) {
    return celsius * 9.0 / 5.0 + 32.0 + celsius + 273.15;
}

int main() {
    double finalResult = 0.0;
    int finalInt = 0;
    int sumOfSquares = 0;

    double t1 = sin(0.5);
    double t2 = cos(0.3);
    double t3 = tan(0.1);
    double t4 = (t1 * t2 + t3) / 2.0;
    double t5 = (t1 * t2 + t3) / 3.0;

    int a = 25, b = 13, c = 7;

    int intRes = ((a * b + c) / (b - c)) % (a + b);
    double arith = ((15.0 + 7.0) * (23.0 - 4.0)) / (5.0 + 2.0);
    int bit3 = (a & b) << (c % 4);
    int bit6 = (a | b) >> (c / 2);

    finalResult += arith;

    finalResult += fmod(28.0, 3.0) * pow(2.0, 3.0);
    finalResult += asin(t4) * acos(t5);

    finalInt += intRes;
    finalInt = (finalInt | bit3) ^ bit6;

    finalInt += bitOperations(42) + 17;
    finalResult += financialCalculations(1000.0, 5.0, 10);
    finalResult += temperatureConversions(25.0);
    finalResult += complexMath(2.0, 3.0);

    for (int i = 1; i <= 10; i++) 
        sumOfSquares += i * i;
        
    finalInt += sumOfSquares / 10;
    finalResult += tan(10.0 / 6.0) * tan(1.0);
    finalResult += exp(1.0) * log(10.0);
    finalResult += sqrt(144.0) * log(27.0);

    if (finalResult > 10000) {
        finalResult = sqrt(finalResult);
        printf("Результат был слишком большим, выполнена коррекция\n");
    } 
    else if (finalResult < 0) {
        finalResult = fabs(finalResult);
        printf("Результат был отрицательным, выполнена коррекция\n");
    }

    finalInt += (int)finalResult + (2 + 3 + 4);

    printf("Результат: %.3f\n", finalResult);
    printf("Целочисленный результат: %d\n", finalInt);
    
    return 0;
}