# Applied Biostatistics, Chapter 1. Getting Started with R: code and data
# https://yanivjb.github.io/biostats-book/q/get1

# Asking logical questions ----------------------------------------------

2 * 3 == 6  # Right way
# 2 * 3 = 6   # Wrong way  

# Pipe together functions with |> ---------------------------------------

log(1000, base = 10)   |>  
    sqrt()             |>  
    round(digits = 2)

# Making vectors in R ---------------------------------------------------

# Making  vectors with c()
c(8, 1, 2)
# Making  vectors with :
1:3 
# Making  vectors with seq
seq(from=-1, to=11, by=3)

# Using vectors ---------------------------------------------------------

range(x = c(1, 2, 3, 2))

# Taking the mean number of flowers per plant.
mean(x = c(1, 2, 3, 2))

# Mathematical operations -----------------------------------------------

# Multiplying a vector of flower numbers 
# by a constant petal number 
4 * c(1, 2, 3, 2)  

# Element-wise  vector  multiplication
c(3, 0.5, 1, 1) * c(1, 2, 3, 2)   

# Other types of vectors ------------------------------------------------

class(c(1, "two"))

# Variable assignment ---------------------------------------------------

x <- 1 # Assign 1 to x
2 *  x # Multiply x by 2

# Variable Assignment ---------------------------------------------------

petals_per_flower <- 4 
num_flowers       <- c(1,   2, 3, 2)
seeds_per_flower  <- c(3, 0.5, 1, 1)

# Math on assigned variables --------------------------------------------

num_flowers       * seeds_per_flower # total seeds (for each plant)

total_seeds <- num_flowers        * seeds_per_flower  

# Applying functions ----------------------------------------------------

sum(num_flowers    * seeds_per_flower)   # total seeds (overall)

# Loading  packages -----------------------------------------------------

# This gives an error until you load the package.
# praise()

library(praise)
praise()

# Structuring an R Script -----------------------------------------------

# Yaniv Brandvain
# Feb 8 2026 (last updated March 1 2026)
# The goal of the script is to record, and show-off our intro to R learning

# NOTE: I need to come back and verify:
   # That these are all prime numbers and 
   # That I did not miss any prime numbers

####################
# Loading packages #
####################
library(conflicted)
library(praise)

####################
#   Starting Code  #
####################

# Goal one make a vector of the first ten prime numbers, and assign it to the variable, primes
primes <- c(2, 3, 5, 7, 11, 13, 17, 19, 23, 29)
length(primes) == 10  # Is this of length 10


# Let's give ourselves a hand
praise(template = "This script is ${adjective}!") 

# Finishing a scripting session -----------------------------------------

praise()
